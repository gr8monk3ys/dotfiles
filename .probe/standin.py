"""Stand-in for the Messages API: turn 1 asks for the probe command, turn 2 ends."""
import http.server, json, sys
CMD = open(sys.argv[2]).read()
class H(http.server.BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"
    def log_message(self, *a): pass
    def send(self, b, kind):
        self.send_response(200); self.send_header("content-type", kind); self.send_header("content-length", str(len(b))); self.end_headers(); self.wfile.write(b)
    def do_HEAD(self): self.send(b"", "text/plain")
    def do_GET(self): self.send(b"{}", "application/json")
    def do_POST(self):
        body = json.loads(self.rfile.read(int(self.headers.get("content-length", 0))) or b"{}")
        done = any(isinstance(m.get("content"), list) and any(c.get("type") == "tool_result" for c in m["content"]) for m in body.get("messages", []))
        tools = "Bash" in [t.get("name") for t in body.get("tools") or []]
        if tools and not done:
            block = {"type": "tool_use", "id": "toolu_1", "name": "Bash", "input": {}}
            delta = {"type": "input_json_delta", "partial_json": json.dumps({"command": CMD, "description": "probe", "timeout": 900000})}
            stop = "tool_use"
        else:
            block = {"type": "text", "text": ""}; delta = {"type": "text_delta", "text": "done"}; stop = "end_turn"
        u = {"input_tokens": 1, "output_tokens": 1}
        msg = {"id": "msg_1", "type": "message", "role": "assistant", "model": body.get("model", "x"), "content": [], "stop_reason": None, "stop_sequence": None, "usage": u}
        ev = [("message_start", {"message": msg}), ("content_block_start", {"index": 0, "content_block": block}), ("content_block_delta", {"index": 0, "delta": delta}),
              ("content_block_stop", {"index": 0}), ("message_delta", {"delta": {"stop_reason": stop, "stop_sequence": None}, "usage": u}), ("message_stop", {})]
        if not body.get("stream"):
            c = [{"type": "text", "text": "done"}]
            return self.send(json.dumps({**msg, "content": c, "stop_reason": "end_turn"}).encode(), "application/json")
        self.send("".join(f"event: {n}\ndata: {json.dumps({'type': n, **d})}\n\n" for n, d in ev).encode(), "text/event-stream")
http.server.ThreadingHTTPServer(("127.0.0.1", int(sys.argv[1])), H).serve_forever()

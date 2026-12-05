#!/bin/bash
# Memory over requests: the release demo answers requests of each kind
# (a body validated and stored then deleted, a class result, a list
# result, a body rejected field by field, a bad path parameter); its
# resident memory
# after 4000 requests and after 40000 differ by less than 4 MB when
# nothing leaks. Prints LEAK CHECK PASSED or LEAK CHECK FAILED.
cd "$(dirname "$0")/.."
PAT=${PAT:-$HOME/src/pat/target/release/pat}
"$PAT" build --release > /dev/null 2>&1
PORT=${PORT:-8766}
./target/release/patapi $PORT > /dev/null 2>&1 &
PID=$!
trap 'kill $PID 2>/dev/null' EXIT
for i in $(seq 50); do curl -s -o /dev/null "http://127.0.0.1:$PORT/" && break; sleep 0.1; done
B="http://127.0.0.1:$PORT"
burst() {
    python3 - "$PORT" "$1" <<'PY'
import socket, sys
port, n = int(sys.argv[1]), int(sys.argv[2])
s = socket.create_connection(("127.0.0.1", port))
body = b'{"name": "x", "tags": ["a", "b"], "email": "e"}'
bad = b'{"name": 5, "tags": [1]}'
def answer():
    length = 0
    status = f.readline()
    while True:
        line = f.readline()
        if line in (b"\r\n", b""):
            break
        if line.lower().startswith(b"content-length:"):
            length = int(line.split(b":")[1])
    return status, f.read(length)
f = s.makefile("rb")
for i in range(n):
    k = i % 5
    if k == 0:
        # a user created, then deleted: the store stays the same size
        s.sendall(b"POST /users HTTP/1.1\r\nContent-Type: application/json\r\nContent-Length: %d\r\n\r\n" % len(body) + body)
        st, b = answer()
        uid = b.split(b'"id":')[1].split(b",")[0]
        s.sendall(b"DELETE /users/" + uid + b" HTTP/1.1\r\n\r\n")
        answer()
    elif k == 1:
        s.sendall(b"GET /users/1 HTTP/1.1\r\n\r\n")
        answer()
    elif k == 2:
        s.sendall(b"GET /users?limit=5&order=by_name HTTP/1.1\r\n\r\n")
        answer()
    elif k == 3:
        s.sendall(b"POST /users HTTP/1.1\r\nContent-Type: application/json\r\nContent-Length: %d\r\n\r\n" % len(bad) + bad)
        answer()
    else:
        s.sendall(b"GET /users/abc HTTP/1.1\r\n\r\n")
        answer()
s.close()
PY
}
rss() { ps -o rss= -p $PID | tr -d ' '; }
burst 4000
a=$(rss)
burst 36000
b=$(rss)
echo "rss after 4000: ${a} KB, after 40000: ${b} KB"
if [ $((b - a)) -lt 4096 ]; then echo "LEAK CHECK PASSED"; else echo "LEAK CHECK FAILED"; exit 1; fi

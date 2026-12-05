#!/bin/bash
# The release demo against a curl script: every route and every error
# case, a UTF-8 body, chunked and oversized bodies, CORS, HEAD, the
# OpenAPI document (valid JSON) and the docs page (its script parses with
# node when node is there). Prints DEMO PASSED or DEMO FAILED.
cd "$(dirname "$0")/.."
PAT=${PAT:-$HOME/src/pat/target/release/pat}
"$PAT" build --release 2>&1 | grep -E "error" && { echo "DEMO FAILED (build)"; exit 1; }
PORT=${PORT:-8765}
./target/release/patapi $PORT > /tmp/patapi_demo.log 2>&1 &
PID=$!
trap 'kill $PID 2>/dev/null' EXIT
for i in $(seq 50); do curl -s -o /dev/null "http://127.0.0.1:$PORT/" && break; sleep 0.1; done
B="http://127.0.0.1:$PORT"
fails=0
# check NAME EXPECTED_STATUS EXPECTED_SUBSTRING curl-args...
check() {
    local name=$1 want=$2 sub=$3; shift 3
    local out code body
    out=$(curl -s -m 5 -w '\n%{http_code}' "$@")
    code=${out##*$'\n'}
    body=${out%$'\n'*}
    if [ "$code" != "$want" ] || [[ "$body" != *"$sub"* ]]; then
        echo "FAIL $name: got $code ${body:0:300}"
        fails=$((fails + 1))
    else
        echo "ok   $name"
    fi
}
check root 200 '"hello from patapi"' $B/
check get_user 200 '{"id":1,"name":"ada","email":"ada@example.org","tags":["admin"]}' $B/users/1
check get_user_encoded 200 '"id":1' "$B/users/%31"
check missing_user 404 '{"detail":"no user 9"}' $B/users/9
check bad_path_int 422 '"loc":["path","id"]' $B/users/abc
check list_page 200 '[{"id":2,"name":"grace","email":null,"tags":[]}]' "$B/users?skip=1&limit=1"
check list_sorted 200 '"name":"ada"' "$B/users?order=by_name"
check list_by_tag 200 '"admin"' "$B/users?tag=admin"
check bad_query 422 '"loc":["query","order"]' "$B/users?order=zz&limit=x"
check unknown_path 404 '{"detail":"Not Found"}' $B/nope
check wrong_method 405 'Method Not Allowed' -X PUT $B/users/1
check create 201 '"name":"hopper","email":null,"tags":[]' -X POST -H 'Content-Type: application/json' -d '{"name":"hopper","email":null}' $B/users
check create_utf8 201 '"name":"é ü 😀"' -X POST -H 'Content-Type: application/json' -d '{"name":"é ü 😀","tags":["x"]}' $B/users
check create_chunked 201 '"name":"chunk"' -X POST -H 'Content-Type: application/json' -H 'Transfer-Encoding: chunked' -d '{"name":"chunk"}' $B/users
check create_wrong_type 422 '"loc":["body","name"]' -X POST -H 'Content-Type: application/json' -d '{"name":5}' $B/users
check create_empty_object 422 '"loc":["body","name"],"msg":"Field required"' -X POST -H 'Content-Type: application/json' -d '{}' $B/users
check create_bad_json 422 '"type":"json_invalid","loc":["body",1],"msg":"JSON decode error"' -X POST -H 'Content-Type: application/json' -d '{bad' $B/users
check create_no_body 422 '"loc":["body"]' -X POST $B/users
head -c 2000000 /dev/zero | tr '\0' 'a' > /tmp/patapi_big.txt
check create_too_large 413 'larger than' -X POST --data-binary @/tmp/patapi_big.txt $B/users
check delete 204 '' -X DELETE $B/users/2
check delete_again 404 'no user 2' -X DELETE $B/users/2
check me_token 200 'you are the admin, calling /me' -H 'X-Token: secret' $B/me
check me_bad_token 401 'bad token' -H 'X-Token: nope' $B/me
check me_no_token 422 '"loc":["header","x-token"]' $B/me
check cors_preflight 200 'OK' -X OPTIONS -H 'Origin: http://localhost:3000' -H 'Access-Control-Request-Method: POST' $B/users
check head 200 '' -I $B/users/1
check openapi 200 '"openapi":"3.1.0"' $B/openapi.json
check docs 200 'SwaggerUIBundle' $B/docs
# headers
curl -s -m 5 -i -H 'X-Token: nope' $B/me | grep -qi '^www-authenticate: Token' && echo "ok   me_header" || { echo "FAIL me_header"; fails=$((fails + 1)); }
curl -s -m 5 -i -H 'Origin: http://localhost:3000' $B/ | grep -qi '^access-control-allow-origin: http://localhost:3000' && echo "ok   cors_header" || { echo "FAIL cors_header"; fails=$((fails + 1)); }
curl -s -m 5 -i -X PUT $B/users/1 | grep -qi '^allow: GET' && echo "ok   allow_header" || { echo "FAIL allow_header"; fails=$((fails + 1)); }
# the OpenAPI document is JSON with the models as components
curl -s -m 5 $B/openapi.json | python3 -c 'import json,sys; d=json.load(sys.stdin); s=d["components"]["schemas"]; assert "User" in s and "NewUser" in s and "Order" in s, s.keys(); assert d["paths"]["/users"]["post"]["requestBody"]["content"]["application/json"]["schema"]["$ref"]=="#/components/schemas/NewUser"' && echo "ok   openapi_json" || { echo "FAIL openapi_json"; fails=$((fails + 1)); }
# the docs page's script is valid JavaScript
if command -v node > /dev/null; then
    curl -s -m 5 $B/docs | python3 -c 'import re,sys; print("\n".join(re.findall(r"<script>(.*?)</script>", sys.stdin.read(), re.S)))' > /tmp/patapi_docs.js
    node --check /tmp/patapi_docs.js && echo "ok   docs_script" || { echo "FAIL docs_script"; fails=$((fails + 1)); }
fi
if [ $fails -eq 0 ]; then echo "DEMO PASSED"; else echo "DEMO FAILED ($fails)"; exit 1; fi

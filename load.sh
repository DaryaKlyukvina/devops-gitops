sudo docker compose exec -T -d demo python -c '
import time
buf = bytearray(64 * 1024 * 1024)
for i in range(0, len(buf), 4096):
    buf[i] = 1
end = time.monotonic() + 120
while time.monotonic() < end:
    pass
'

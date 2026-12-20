import json
import pathlib
import sys

directory = pathlib.Path("/var/lib/docker/containers") / sys.argv[1]
hostconfig = directory / "hostconfig.json"
config = directory / "config.v2.json"
host = json.loads(hostconfig.read_text())
meta = json.loads(config.read_text())
bindings = host["PortBindings"]
ports = meta["Config"]["ExposedPorts"]
expected = [{"HostIp": "127.0.0.1", "HostPort": "8080"}]
assert bindings.get("80/tcp") == expected and "81/tcp" not in bindings
assert "80/tcp" in ports and "81/tcp" not in ports
assert meta["Name"] == "/custom-nginx-t2"
bindings["81/tcp"] = bindings.pop("80/tcp")
ports["81/tcp"] = ports.pop("80/tcp")
for path, value in ((hostconfig, host), (config, meta)):
    backup = path.with_suffix(".json.netology-before")
    backup.write_bytes(path.read_bytes())
    backup.chmod(0o600)
    temporary = path.with_suffix(".json.netology-new")
    temporary.write_text(json.dumps(value))
    temporary.chmod(path.stat().st_mode & 0o777)
    temporary.replace(path)
print("PortBindings:", json.dumps(bindings))
print("ExposedPorts:", json.dumps(ports))

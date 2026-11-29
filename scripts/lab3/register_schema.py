#!/usr/bin/env python3
"""Register an explicit Avro subject and BACKWARD compatibility before services start."""
import json
import os
from pathlib import Path
from urllib.request import Request, urlopen

base = os.environ["SCHEMA_REGISTRY_URL"].rstrip("/")
subject = "order-created-value"
schema = json.loads(Path("/init/OrderCreatedEvent.avsc").read_text())


def call(path, method, payload):
    request = Request(base + path, data=json.dumps(payload).encode("utf-8"),
                      headers={"Content-Type": "application/vnd.schemaregistry.v1+json"},
                      method=method)
    with urlopen(request, timeout=15) as response:
        return json.load(response)


compat = call("/config/" + subject, "PUT", {"compatibility": "BACKWARD"})
registered = call("/subjects/" + subject + "/versions", "POST",
                  {"schemaType": "AVRO", "schema": json.dumps(schema, ensure_ascii=False)})
print("SCHEMA_REGISTERED subject=%s id=%s compatibility=%s" %
      (subject, registered["id"], compat["compatibility"]))

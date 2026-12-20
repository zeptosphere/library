#!/usr/bin/env python3
"""Provision one Library package from its JSON definitions.

Standard-library Python against the Morpheus HTTP API. The former `.proteus`
scripts and the Proteus tool are no longer needed.

    python3 tools/provision.py --base http://127.0.0.1:5070 --key dev-key-123 examples/notes/provision/setup.json

A declaration is merged into a living space:

- a field wrapped as {"$keep": value} is written only when the field is absent;
- other declared fields, hooks and schedules are refreshed from the definition;
- fields and hooks not mentioned are left alone.

`__BASE__` in a string is replaced by --base. Hook references of the form
{"$ref": "urn:...#hook"} are resolved to the referenced hook's code.
"""
import argparse
import copy
import json
import os
import sys
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

CONTEXT = "https://sodea.org/context/1"


def request(base, key, method, path, payload=None):
    headers = {"Accept": "application/json"}
    if key:
        headers["X-API-Key"] = key
    body = None
    if payload is not None:
        headers["Content-Type"] = "application/json"
        body = json.dumps(payload, ensure_ascii=False).encode("utf-8")
    req = urllib.request.Request(base.rstrip("/") + path, data=body, method=method, headers=headers)
    try:
        with urllib.request.urlopen(req, timeout=30) as resp:
            raw = resp.read().decode("utf-8")
            if not raw:
                return resp.status, None
            try:
                return resp.status, json.loads(raw)
            except ValueError:
                return resp.status, raw
    except urllib.error.HTTPError as exc:
        raw = exc.read().decode("utf-8", "replace")
        if exc.code == 404:
            return 404, None
        raise RuntimeError("HTTP %s for %s %s: %s" % (exc.code, method, path, raw[:400])) from exc
    except urllib.error.URLError as exc:
        raise RuntimeError("Cannot reach %s — is the server running? (%s)" % (base, exc.reason)) from exc


def object_path(identity, full=False):
    path = "/objects/" + urllib.parse.quote(identity, safe=":")
    return path + ("?full=1" if full else "")


def hook_registry(definitions):
    """All hook code known in this package, for resolving $ref without a round trip."""
    registry = {}
    for entity in definitions.get("entities", []):
        identity = entity["id"]
        fields = entity.get("fields") or {}
        private = fields.get("_private") or {}
        for name, value in (private.get("hooks") or {}).items():
            if isinstance(value, dict) and isinstance(value.get("code"), str):
                registry[(identity, name)] = value["code"]
        for name, code in (entity.get("hooks") or {}).items():
            if isinstance(code, str):
                registry[(identity, name)] = code
    return registry


def fetch_hook(base, key, identity, name):
    status, doc = request(base, key, "GET", object_path(identity, full=True))
    if status == 404 or not isinstance(doc, dict):
        raise RuntimeError("Hook reference target not found: %s#%s" % (identity, name))
    hooks = (doc.get("_private") or {}).get("hooks") or {}
    hook = hooks.get(name)
    if not isinstance(hook, dict) or not isinstance(hook.get("code"), str):
        raise RuntimeError("Hook reference target has no code: %s#%s" % (identity, name))
    return hook["code"]


def resolve(value, base, key, registry, base_url):
    if isinstance(value, dict):
        if len(value) == 1 and "$ref" in value and isinstance(value["$ref"], str):
            ref = value["$ref"]
            if "#" not in ref:
                raise RuntimeError("Malformed hook reference: %r" % ref)
            target, name = ref.split("#", 1)
            code = registry.get((target, name))
            if code is None:
                code = fetch_hook(base, key, target, name)
            return {"language": "python", "code": code}
        out = {}
        for k, v in value.items():
            out[k] = resolve(v, base, key, registry, base_url)
        return out
    if isinstance(value, list):
        return [resolve(v, base, key, registry, base_url) for v in value]
    if isinstance(value, str):
        return value.replace("__BASE__", base_url)
    return value


def merge_value(current, declared, present):
    if isinstance(declared, dict) and len(declared) == 1 and "$keep" in declared:
        if present:
            return copy.deepcopy(current)
        return copy.deepcopy(declared["$keep"])
    if isinstance(declared, dict):
        base = current if isinstance(current, dict) else {}
        out = copy.deepcopy(base)
        for key, value in declared.items():
            out[key] = merge_value(base.get(key), value, key in base)
        return out
    return copy.deepcopy(declared)


def declared_fields(entity, base, key, registry, base_url):
    fields = copy.deepcopy(entity.get("fields") or {})
    hooks = entity.get("hooks") or {}
    if hooks:
        private = fields.setdefault("_private", {})
        if not isinstance(private, dict):
            private = {"hooks": {}}
            fields["_private"] = private
        hook_map = private.setdefault("hooks", {})
        for name, code in hooks.items():
            hook_map[name] = {"language": "python", "code": code}
    fields = resolve(fields, base, key, registry, base_url)
    return fields


def main():
    parser = argparse.ArgumentParser(description=__doc__,
                                     formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("definition", type=Path, help="path to the package's JSON definition")
    parser.add_argument("--base", default=os.environ.get("BASE", "http://127.0.0.1:5070"))
    parser.add_argument("--key", default=os.environ.get("KEY", "dev-key-123"))
    parser.add_argument("--quiet", action="store_true")
    args = parser.parse_args()
    base = args.base.rstrip("/")
    definitions = json.loads(args.definition.read_text(encoding="utf-8"))
    registry = hook_registry(definitions)

    try:
        request(base, args.key, "GET", "/health/ready")
    except RuntimeError as exc:
        print("The server is not reachable at %s. (%s)" % (base, exc), file=sys.stderr)
        return 1

    for entity in definitions.get("entities", []):
        identity = entity["id"]
        status, existing = request(base, args.key, "GET", object_path(identity, full=True))
        if status == 404:
            existing = None
        fields = declared_fields(entity, base, args.key, registry, base)
        base_doc = existing if isinstance(existing, dict) else {"@context": CONTEXT, "@id": identity}
        doc = merge_value(base_doc, fields, True)
        if not isinstance(doc, dict):
            doc = {"@context": CONTEXT, "@id": identity}
        doc["@id"] = identity
        for subscription in entity.get("subscriptions", []):
            if not isinstance(subscription, dict):
                continue
            private = doc.setdefault("_private", {})
            subscriptions = private.setdefault("subscriptions", [])
            if not isinstance(subscriptions, list):
                subscriptions = []
                private["subscriptions"] = subscriptions
            event_type = subscription.get("eventType")
            filt = subscription.get("filter") or {}
            if not any(isinstance(s, dict) and s.get("eventType") == event_type and (s.get("filter") or {}) == filt
                       for s in subscriptions):
                subscriptions.append({"eventType": event_type, "filter": filt})
        if existing is None:
            request(base, args.key, "PUT", object_path(identity), doc)
            if not args.quiet:
                print("  created    %s" % identity)
        elif doc != existing:
            request(base, args.key, "PUT", object_path(identity), doc)
            if not args.quiet:
                print("  updated    %s" % identity)
        elif not args.quiet:
            print("  unchanged  %s" % identity)
    if not args.quiet:
        print("Provisioned %d entities." % len(definitions.get("entities", [])))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

"""Offline provider tests: request contracts, user-key isolation and failures."""
import io
import json
from pathlib import Path
import sys
import unittest
from unittest.mock import patch
from urllib.error import HTTPError, URLError
from urllib.request import Request

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from providers import ProviderConfig, ProviderError, ProviderTransport, provider_catalog, test_connection, _NoRedirect
from conversation import ConversationModel


KEY = "sk-ct2-offline-secret-never-send"
SCHEMA = {"type": "object", "additionalProperties": False,
          "properties": {"status": {"type": "string"}}, "required": ["status"]}
PAYLOAD = {"model": "old-local-model", "messages": [{"role": "system", "content": "Be helpful."},
           {"role": "user", "content": "Return JSON."}], "format": SCHEMA,
           "options": {"num_predict": 512}, "stream": False, "think": False}


def cfg(provider="openai", **kwargs):
    values = {"provider": provider, "model": "test-model", "api_key": KEY}
    if provider == "compatible":
        values["base_url"] = "https://example.test/v1"
    values.update(kwargs)
    return ProviderConfig.from_payload(values)


def completion(content='{"status":"ok"}', finish_reason="stop", **extra):
    return {"choices": [{"finish_reason": finish_reason, "message": {"content": content, **extra}}],
            "usage": {"prompt_tokens": 30, "completion_tokens": 8}}


class Opener:
    def __init__(self, value=None, error=None, raw=None):
        self.value, self.error, self.raw, self.calls = value, error, raw, []

    def open(self, request, timeout):
        self.calls.append((request, timeout))
        if self.error:
            raise self.error
        return io.BytesIO(self.raw if self.raw is not None else json.dumps(self.value).encode())


class ProviderConfigTest(unittest.TestCase):
    def test_catalog_is_copied_and_has_all_providers(self):
        catalog = provider_catalog()
        self.assertEqual({x["id"] for x in catalog}, {"openai", "gemini", "anthropic", "compatible", "ollama"})
        catalog[0]["base_url"] = "tampered"
        self.assertEqual(provider_catalog()[0]["base_url"], "https://api.openai.com/v1")

    def test_key_is_not_public_or_repr(self):
        config = cfg()
        self.assertNotIn(KEY, repr(config))
        self.assertNotIn(KEY, repr(ProviderTransport(config)))
        self.assertNotIn(KEY, json.dumps(config.public()))
        self.assertNotIn("api_key", config.public())

    def test_invalid_key_or_model(self):
        for values in ({"model": ""}, {"model": "\n"}, {"api_key": ""}, {"api_key": KEY + "\nheader: x"},
                       {"model": KEY}, {"structured_output": "yaml"}, {"max_output_tokens": True},
                       {"max_output_tokens": 10}, {"provider": "unknown"}):
            with self.subTest(values=values), self.assertRaises(ValueError):
                cfg(**values)

    def test_official_provider_does_not_accept_custom_url(self):
        for provider in ("openai", "gemini", "anthropic"):
            with self.subTest(provider=provider), self.assertRaises(ValueError):
                cfg(provider, base_url="https://example.test/v1")

    def test_http_only_on_loopback_and_no_url_secrets(self):
        for url in ("http://127.0.0.1:8000/v1", "http://localhost:8000/v1", "http://[::1]:8000/v1"):
            self.assertEqual(cfg("compatible", base_url=url, api_key="").base_url, url)
        for url in ("http://example.test/v1", "https://user:pass@example.test/v1", "https://example.test/v1?key=x",
                    "https://example.test/#secret", "file:///tmp/model", "https://example.test/v1/chat/completions",
                    "https://example.test\n/v1", "https://example.test/v1/" + KEY):
            with self.subTest(url=url), self.assertRaises(ValueError):
                cfg("compatible", base_url=url)


class ProviderTransportTest(unittest.TestCase):
    def test_openai_request_uses_user_model_and_header_key(self):
        opener = Opener(completion())
        result = ProviderTransport(cfg(), opener=opener)(PAYLOAD, 30)
        request, timeout = opener.calls[0]
        body = json.loads(request.data)
        self.assertEqual(request.full_url, "https://api.openai.com/v1/chat/completions")
        self.assertEqual(request.get_header("Authorization"), "Bearer " + KEY)
        self.assertNotIn(KEY, request.data.decode())
        self.assertEqual(body["model"], "test-model")
        self.assertEqual(body["response_format"]["json_schema"]["schema"], SCHEMA)
        self.assertEqual(body["max_completion_tokens"], 4096)
        self.assertIs(body["store"], False)
        self.assertNotIn("think", body)
        self.assertNotIn("temperature", body)
        self.assertEqual(timeout, 30)
        self.assertEqual(result["eval_count"], 8)
        self.assertEqual(json.loads(result["message"]["content"]), {"status": "ok"})

    def test_gemini_compatibility_endpoint(self):
        opener = Opener(completion())
        ProviderTransport(cfg("gemini"), opener=opener)(PAYLOAD, 30)
        request = opener.calls[0][0]
        self.assertEqual(request.full_url, "https://generativelanguage.googleapis.com/v1beta/openai/chat/completions")
        self.assertIn("max_tokens", json.loads(request.data))

    def test_compatible_modes(self):
        for mode in ("json_schema", "json_object", "text"):
            opener = Opener(completion())
            ProviderTransport(cfg("compatible", structured_output=mode), opener=opener)(PAYLOAD, 30)
            body = json.loads(opener.calls[0][0].data)
            if mode == "text":
                self.assertNotIn("response_format", body)
            else:
                self.assertEqual(body["response_format"]["type"], mode)
            self.assertIn("Return only a JSON object", body["messages"][0]["content"])

    def test_anthropic_forced_tool_and_headers(self):
        opener = Opener({"stop_reason": "tool_use", "content": [{"type": "tool_use", "name": "ct2_response", "input": {"status": "ok"}}]})
        result = ProviderTransport(cfg("anthropic"), opener=opener)(PAYLOAD, 30)
        request = opener.calls[0][0]
        body = json.loads(request.data)
        self.assertEqual(request.full_url, "https://api.anthropic.com/v1/messages")
        self.assertEqual(request.get_header("X-api-key"), KEY)
        self.assertEqual(request.get_header("Anthropic-version"), "2023-06-01")
        self.assertNotIn("Authorization", request.headers)
        self.assertTrue(all(m["role"] != "system" for m in body["messages"]))
        self.assertEqual(body["tools"][0]["input_schema"], SCHEMA)
        self.assertEqual(body["tool_choice"], {"type": "tool", "name": "ct2_response"})
        self.assertEqual(json.loads(result["message"]["content"]), {"status": "ok"})

    def test_anthropic_prompted_json(self):
        opener = Opener({"stop_reason": "end_turn", "content": [{"type": "text", "text": '```json\n{"status":"ok"}\n```'}]})
        result = ProviderTransport(cfg("anthropic", structured_output="text"), opener=opener)(PAYLOAD)
        self.assertNotIn("tools", json.loads(opener.calls[0][0].data))
        self.assertEqual(json.loads(result["message"]["content"]), {"status": "ok"})

    def test_ollama_schema_and_timing(self):
        opener = Opener({"done": True, "done_reason": "stop", "message": {"content": '{"status":"ok"}'},
                         "eval_duration": 25, "eval_count": 8})
        result = ProviderTransport(cfg("ollama", api_key=""), opener=opener)(PAYLOAD)
        request = opener.calls[0][0]
        self.assertEqual(request.full_url, "http://127.0.0.1:11434/api/chat")
        self.assertNotIn("Authorization", request.headers)
        self.assertEqual(json.loads(request.data)["format"], SCHEMA)
        self.assertEqual(result["eval_duration"], 25)

    def test_echoed_key_redacted_from_plain_and_escaped_json(self):
        for content in ('A response echoing ' + KEY, json.dumps({"reply": KEY}),
                        '{"reply":"' + ''.join('\\u%04x' % ord(c) for c in KEY) + '"}'):
            result = ProviderTransport(cfg(), opener=Opener(completion(content)))(PAYLOAD)
            self.assertNotIn(KEY, json.dumps(result))
            self.assertIn("[redacted]", result["message"]["content"])

    def test_http_error_does_not_expose_provider_body_or_url(self):
        error = HTTPError("https://example.test/" + KEY, 401, KEY, {}, io.BytesIO(KEY.encode()))
        with self.assertRaises(ProviderError) as caught:
            ProviderTransport(cfg(), opener=Opener(error=error))(PAYLOAD)
        self.assertNotIn(KEY, str(caught.exception))
        self.assertIn("401", str(caught.exception))

    def test_connection_errors_are_sanitized(self):
        for error in (URLError(KEY), TimeoutError(KEY), OSError(KEY)):
            with self.subTest(error=type(error).__name__), self.assertRaises(ProviderError) as caught:
                ProviderTransport(cfg(), opener=Opener(error=error))(PAYLOAD)
            self.assertNotIn(KEY, str(caught.exception))

    def test_refusal_truncation_empty_and_malformed_rejected(self):
        cases = [completion(finish_reason="length"), completion(refusal=KEY), completion(finish_reason="content_filter"),
                 completion(content=None), {"error": {"message": KEY}}, {"choices": []}, []]
        for response in cases:
            with self.subTest(response=response), self.assertRaises(ProviderError) as caught:
                ProviderTransport(cfg(), opener=Opener(response))(PAYLOAD)
            self.assertNotIn(KEY, str(caught.exception))

    def test_response_byte_limit_and_invalid_json(self):
        for raw in (b"x" * 2_000_001, b"not json", b"\xff"):
            with self.subTest(size=len(raw)), self.assertRaises(ProviderError):
                ProviderTransport(cfg(), opener=Opener(raw=raw))(PAYLOAD)

    def test_anthropic_wrong_tool_rejected(self):
        response = {"stop_reason": "tool_use", "content": [{"type": "tool_use", "name": "run_shell", "input": {}}]}
        with self.assertRaises(ProviderError):
            ProviderTransport(cfg("anthropic"), opener=Opener(response))(PAYLOAD)

    def test_test_connection_validates_json(self):
        with patch("providers.ProviderTransport", return_value=lambda payload, timeout: {"message": {"content": '{"status":"ok"}'}}):
            result = test_connection(cfg())
            self.assertTrue(result["ok"])
            self.assertNotIn(KEY, json.dumps(result))
        with patch("providers.ProviderTransport", return_value=lambda payload, timeout: {"message": {"content": "hello"}}):
            with self.assertRaises(ProviderError):
                test_connection(cfg())

    def test_existing_conversation_validates_provider_response(self):
        content = json.dumps({"action": "chat", "reply": "Hello!", "protein": "", "host_query": ""})
        transport = ProviderTransport(cfg(), opener=Opener(completion(content)))
        conversation = ConversationModel(model="test-model", transport=transport)
        decision = conversation.respond([{"role": "user", "text": "Hi"}], {})
        self.assertEqual(decision["reply"], "Hello!")
        self.assertNotIn(KEY, json.dumps(conversation.events))

    def test_redirect_is_not_followed(self):
        transport = ProviderTransport(cfg())
        handler = next(h for h in transport.opener.handlers if isinstance(h, _NoRedirect))
        request = Request("https://api.openai.com/v1/chat/completions", data=b"{}", headers={"Authorization": "Bearer " + KEY})
        for code in (301, 302, 303, 307, 308):
            with self.assertRaises(ProviderError):
                handler.http_error_302(request, io.BytesIO(), code, "Redirect", {"location": "https://unrelated.test/secret-target"})

    def test_ct2_availability_reaches_model_context(self):
        opener = Opener(completion(json.dumps({"action": "chat", "reply": "Please install CT2 in Settings.", "protein": "", "host_query": ""})))
        conversation = ConversationModel(model="test-model", transport=ProviderTransport(cfg(), opener=opener))
        conversation.respond([{"role": "user", "text": "How can I generate DNA?"}], {"ct2_available": False, "capabilities": ["chat"]})
        request = json.loads(opener.calls[0][0].data)
        self.assertIn('"ct2_available":false', json.dumps(request["messages"], ensure_ascii=False).replace('\\"', '"'))


if __name__ == "__main__":
    unittest.main()

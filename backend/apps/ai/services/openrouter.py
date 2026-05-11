import json
import unicodedata
from typing import Any

import httpx
from django.conf import settings


def _normalize_string(s: str) -> str:
    """Normalize string to remove accents and special chars for HTTP headers"""
    if not isinstance(s, str):
        return str(s)
    # NFKD normalization + encode to ASCII, ignoring errors
    return unicodedata.normalize('NFKD', s).encode('ASCII', 'ignore').decode('ASCII')


class OpenRouterClient:
    def __init__(self) -> None:
        self.api_key = settings.OPENROUTER_API_KEY
        self.model = settings.OPENROUTER_MODEL
        self.base_url = settings.OPENROUTER_BASE_URL.rstrip("/")

    def chat(self, messages: list[dict[str, str]], *, temperature: float = 0.2) -> str:
        if not self.api_key:
            raise RuntimeError("OPENROUTER_API_KEY is not configured")

        response = httpx.post(
            f"{self.base_url}/chat/completions",
            headers={
                "Authorization": f"Bearer {self.api_key}",
                "HTTP-Referer": _normalize_string(settings.OPENROUTER_SITE_URL),
                "X-Title": _normalize_string(settings.OPENROUTER_APP_NAME),
                "Content-Type": "application/json",
            },
            json={
                "model": self.model,
                "messages": messages,
                "temperature": temperature,
            },
            timeout=90,
        )
        response.raise_for_status()
        payload = response.json()
        return payload["choices"][0]["message"]["content"]

    def json_chat(self, messages: list[dict[str, str]], *, temperature: float = 0.2) -> dict[str, Any]:
        content = self.chat(messages, temperature=temperature)
        return self._parse_json(content)

    @staticmethod
    def _parse_json(content: str) -> dict[str, Any]:
        """
        Parse JSON from LLM output that may be wrapped in Markdown code blocks.
        Handles all common patterns:
          - ```json ... ```
          - ``` ... ```
          - Plain JSON
          - JSON preceded/followed by explanatory text
        """
        import re

        text = content.strip()

        # 1. Extract content from a fenced code block (```json ... ``` or ``` ... ```)
        fence_match = re.search(r"```(?:json)?\s*\n?(.*?)```", text, re.DOTALL)
        if fence_match:
            text = fence_match.group(1).strip()

        # 2. If no fence found, try to extract the first {...} or [...] block
        if not fence_match:
            # Find the first { or [ and the matching closing bracket
            for start_char, end_char in [('{', '}'), ('[', ']')]:
                start = text.find(start_char)
                if start != -1:
                    # Walk backwards from end to find matching close
                    end = text.rfind(end_char)
                    if end != -1 and end > start:
                        text = text[start:end + 1]
                        break

        return json.loads(text)

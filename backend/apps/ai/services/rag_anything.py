import asyncio
import os
from functools import partial
from pathlib import Path
from typing import Any

from django.conf import settings


class RAGAnythingService:
    """Adapter around RAG-Anything with a safe local fallback.

    RAG-Anything is heavy and depends on parser/runtime tools such as MinerU and
    optional document converters. This service uses the real multimodal pipeline
    when it is installed, while keeping the Django API usable during local setup.
    """

    DEFAULT_CONTEXT_QUERY = (
        "Extract the educational content of this document for a learning app. "
        "Include a short summary, detailed concepts, key definitions, formulas, "
        "tables, visual elements, examples, and anything useful to generate quizzes."
    )

    def process_document(self, file_path: str) -> dict[str, Any]:
        path = Path(file_path).resolve()
        metadata: dict[str, Any] = {
            "parser": settings.RAG_PARSER,
            "parse_method": settings.RAG_PARSE_METHOD,
            "file_name": path.name,
            "rag_enabled": False,
        }

        if not path.exists():
            return {
                **metadata,
                "warning": f"Document not found: {path}",
                "text": "",
            }

        if not getattr(settings, "RAG_ANYTHING_ENABLED", False):
            return {
                **metadata,
                "warning": "RAG-Anything/MinerU is disabled; using PDF text fallback.",
                "text": self._fallback_text(path),
            }

        try:
            return asyncio.run(self._process_document_async(path, metadata))
        except RuntimeError as exc:
            if "asyncio.run() cannot be called" not in str(exc):
                return self._failed(metadata, path, exc)
            loop = asyncio.new_event_loop()
            try:
                return loop.run_until_complete(self._process_document_async(path, metadata))
            finally:
                loop.close()
        except Exception as exc:  # pragma: no cover - external parser guard
            return self._failed(metadata, path, exc)

    async def _process_document_async(self, path: Path, metadata: dict[str, Any]) -> dict[str, Any]:
        try:
            from lightrag.llm.openai import openai_complete_if_cache, openai_embed
            from lightrag.utils import EmbeddingFunc
            from raganything import RAGAnything, RAGAnythingConfig
        except Exception as exc:  # pragma: no cover - optional dependency guard
            return {
                **metadata,
                "warning": f"RAG-Anything unavailable: {exc}",
                "text": self._fallback_text(path),
            }

        if not settings.OPENROUTER_API_KEY:
            return {
                **metadata,
                "warning": "OPENROUTER_API_KEY is not configured; RAG query disabled.",
                "text": self._fallback_text(path),
            }

        config = RAGAnythingConfig(
            working_dir=settings.RAG_WORKING_DIR,
            parser=settings.RAG_PARSER,
            parse_method=settings.RAG_PARSE_METHOD,
            enable_image_processing=True,
            enable_table_processing=True,
            enable_equation_processing=True,
        )

        def llm_model_func(prompt, system_prompt=None, history_messages=None, **kwargs):
            return openai_complete_if_cache(
                settings.OPENROUTER_MODEL,
                prompt,
                system_prompt=system_prompt,
                history_messages=history_messages or [],
                api_key=settings.OPENROUTER_API_KEY,
                base_url=settings.OPENROUTER_BASE_URL,
                **kwargs,
            )

        def vision_model_func(
            prompt,
            system_prompt=None,
            history_messages=None,
            image_data=None,
            messages=None,
            **kwargs,
        ):
            if messages:
                return openai_complete_if_cache(
                    settings.RAG_VISION_MODEL,
                    "",
                    messages=messages,
                    api_key=settings.OPENROUTER_API_KEY,
                    base_url=settings.OPENROUTER_BASE_URL,
                    **kwargs,
                )
            if image_data:
                return openai_complete_if_cache(
                    settings.RAG_VISION_MODEL,
                    "",
                    messages=[
                        {"role": "system", "content": system_prompt} if system_prompt else None,
                        {
                            "role": "user",
                            "content": [
                                {"type": "text", "text": prompt},
                                {
                                    "type": "image_url",
                                    "image_url": {"url": f"data:image/jpeg;base64,{image_data}"},
                                },
                            ],
                        },
                    ],
                    api_key=settings.OPENROUTER_API_KEY,
                    base_url=settings.OPENROUTER_BASE_URL,
                    **kwargs,
                )
            return llm_model_func(prompt, system_prompt, history_messages or [], **kwargs)

        embed_callable = getattr(openai_embed, "func", openai_embed)

        embedding_func = EmbeddingFunc(
            embedding_dim=settings.RAG_EMBEDDING_DIM,
            max_token_size=settings.RAG_EMBEDDING_MAX_TOKENS,
            func=partial(
                embed_callable,
                model=settings.RAG_EMBEDDING_MODEL,
                api_key=settings.OPENROUTER_API_KEY,
                base_url=settings.OPENROUTER_BASE_URL,
            ),
        )

        rag = RAGAnything(
            config=config,
            llm_model_func=llm_model_func,
            vision_model_func=vision_model_func,
            embedding_func=embedding_func,
        )

        parser_installed = False
        try:
            parser_installed = bool(rag.check_parser_installation())
        except Exception as exc:
            metadata["parser_check_warning"] = str(exc)

        output_dir = Path(settings.RAG_OUTPUT_DIR)
        output_dir.mkdir(parents=True, exist_ok=True)
        temp_dir = Path(settings.BASE_DIR) / "tmp" / "mineru"
        temp_dir.mkdir(parents=True, exist_ok=True)
        os.environ["TMP"] = str(temp_dir)
        os.environ["TEMP"] = str(temp_dir)

        await rag.process_document_complete(
            file_path=str(path),
            output_dir=str(output_dir),
            parse_method=settings.RAG_PARSE_METHOD,
        )

        query = getattr(settings, "RAG_CONTEXT_QUERY", self.DEFAULT_CONTEXT_QUERY)
        extracted_text = await rag.aquery(query, mode=settings.RAG_QUERY_MODE)

        return {
            **metadata,
            "rag_enabled": True,
            "parser_installed": parser_installed,
            "working_dir": settings.RAG_WORKING_DIR,
            "output_dir": str(output_dir),
            "query_mode": settings.RAG_QUERY_MODE,
            "text": str(extracted_text),
        }

    def _failed(self, metadata: dict[str, Any], path: Path, exc: Exception) -> dict[str, Any]:
        return {
            **metadata,
            "warning": f"RAG processing failed: {exc}",
            "text": self._fallback_text(path),
        }

    def _fallback_text(self, path: Path) -> str:
        if path.suffix.lower() in {".txt", ".md", ".csv", ".json"}:
            return path.read_text(encoding="utf-8", errors="ignore")
        if path.suffix.lower() == ".pdf":
            try:
                from pypdf import PdfReader

                reader = PdfReader(str(path))
                pages = [
                    page.extract_text() or ""
                    for page in reader.pages
                ]
                text = "\n\n".join(page.strip() for page in pages if page.strip())
                if text:
                    return text
            except Exception as exc:
                return (
                    f"Document uploaded: {path.name}. PDF fallback extraction failed: {exc}. "
                    "Install and configure RAG-Anything/MinerU to extract images, tables and formulas."
                )
        return (
            f"Document uploaded: {path.name}. Install and configure RAG-Anything/MinerU "
            "to extract text, images, tables and formulas."
        )

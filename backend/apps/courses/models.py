from django.conf import settings
from django.db import models


class Course(models.Model):
    class Status(models.TextChoices):
        UPLOADED = "uploaded", "Uploaded"
        PROCESSING = "processing", "Processing"
        READY = "ready", "Ready"
        PARTIAL = "partial", "Partial"
        FAILED = "failed", "Failed"

    owner = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name="courses")
    title = models.CharField(max_length=255)
    description = models.TextField(blank=True)
    file = models.FileField(upload_to="courses/%Y/%m/%d/")
    original_filename = models.CharField(max_length=255, blank=True)
    content_type = models.CharField(max_length=120, blank=True)
    status = models.CharField(max_length=20, choices=Status.choices, default=Status.UPLOADED)
    extracted_text = models.TextField(blank=True)
    short_summary = models.TextField(blank=True)
    detailed_summary = models.TextField(blank=True)
    key_points = models.JSONField(default=list, blank=True)
    formulas = models.JSONField(default=list, blank=True)
    flashcards = models.JSONField(default=list, blank=True)
    revision_recommendations = models.JSONField(default=list, blank=True)
    rag_metadata = models.JSONField(default=dict, blank=True)
    error_message = models.TextField(blank=True)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        ordering = ["-created_at"]

    def __str__(self) -> str:
        return self.title

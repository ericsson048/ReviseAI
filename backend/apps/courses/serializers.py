from rest_framework import serializers

from .models import Course


class CourseSerializer(serializers.ModelSerializer):
    owner_id = serializers.IntegerField(source="owner.id", read_only=True)
    file_url = serializers.SerializerMethodField()

    class Meta:
        model = Course
        fields = [
            "id",
            "owner_id",
            "title",
            "description",
            "file",
            "file_url",
            "original_filename",
            "content_type",
            "status",
            "short_summary",
            "detailed_summary",
            "key_points",
            "formulas",
            "flashcards",
            "revision_recommendations",
            "rag_metadata",
            "error_message",
            "created_at",
            "updated_at",
        ]
        read_only_fields = [
            "owner_id",
            "original_filename",
            "content_type",
            "status",
            "short_summary",
            "detailed_summary",
            "key_points",
            "formulas",
            "flashcards",
            "revision_recommendations",
            "rag_metadata",
            "error_message",
            "created_at",
            "updated_at",
        ]

    def get_file_url(self, obj) -> str | None:
        request = self.context.get("request")
        if not obj.file:
            return None
        url = obj.file.url
        return request.build_absolute_uri(url) if request else url

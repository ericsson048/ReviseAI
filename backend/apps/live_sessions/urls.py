from django.urls import include, path
from rest_framework.routers import DefaultRouter

from .views import LiveSessionViewSet, PublicLiveSessionViewSet

router = DefaultRouter()
router.register("sessions", LiveSessionViewSet, basename="live-sessions")
router.register("public", PublicLiveSessionViewSet, basename="public-live-sessions")

urlpatterns = [path("", include(router.urls))]

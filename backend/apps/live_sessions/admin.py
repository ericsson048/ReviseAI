from django.contrib import admin

from .models import LiveAnswer, LiveParticipant, LiveSession

admin.site.register(LiveSession)
admin.site.register(LiveParticipant)
admin.site.register(LiveAnswer)

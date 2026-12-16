from django.contrib import admin
from django.urls import path
from vragenlijst import views

urlpatterns = [
<<<<<<< HEAD
    path('vraag/<int:vraag_id>/', views.vraag_detail, name='vraag_detail'),
    path('contact-versturen/', views.contact_versturen, name='contact_versturen'),
=======
    path('', views.home_view, name='vragenlijst'),
    path('vraag/<int:vraag_id>/', views.vraag_view, name='vraag'),
    path('resultaat/', views.resultaat_view, name='resultaat'),
    path('admin/', admin.site.urls),
>>>>>>> 22104d4f53c509bc5bdf8a0a51a753922e7d6d7d
]
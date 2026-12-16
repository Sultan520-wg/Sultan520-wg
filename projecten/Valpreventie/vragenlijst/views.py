<<<<<<< HEAD
from django.shortcuts import redirect, render, get_object_or_404
from .models import Vraag, Choice
=======
from django.shortcuts import render, redirect, get_object_or_404
from .models import Vraag
>>>>>>> 22104d4f53c509bc5bdf8a0a51a753922e7d6d7d

def home_view(request):
    return render(request, "vragenlijst/index.html")

<<<<<<< HEAD
    if request.method == 'POST':
        choice_id = request.POST.get('keuze')
        gekozen_optie = get_object_or_404(Choice, pk=choice_id)

    
        totaalscore = request.session.get('totaalscore', 0)
        
       
        totaalscore += gekozen_optie.punten
        
       
        request.session['totaalscore'] = totaalscore

        if volgende_vraag:
            return redirect('vraag_detail', vraag_id=volgende_vraag.id)
        else:
            return bereken_uitslag(request)

    
    if vraag_id == 1:
        request.session['totaalscore'] = 0

    return render(request, 'vragenlijst/index.html', {'vraag': vraag, 'volgende_vraag': volgende_vraag})

def bereken_uitslag(request):
    score = request.session.get('totaalscore', 0)
    
    
    toon_formulier = False

    if score < 20:
        uitslag = "Geen zorgen."
        toon_formulier = False  
    elif 20 <= score <= 40:
        uitslag = "Je kan hulp zoeken."
        toon_formulier = True   
    else:
        uitslag = "Het is verstandig om hulp te zoeken."
        toon_formulier = True  

    
    return render(request, 'vragenlijst/klaar.html', {
        'uitslag': uitslag, 
        'score': score, 
        'toon_formulier': toon_formulier
    })
def contact_versturen(request):
    if request.method == 'POST':
       
        naam = request.POST.get('naam')
        locatie = request.POST.get('locatie')
        contact = request.POST.get('contact')

       
        return render(request, 'vragenlijst/bedankt.html', {'naam': naam})
    
    return redirect('vraag_detail', vraag_id=1)
=======
def vraag_view(request, vraag_id):
    vraag = get_object_or_404(Vraag, id=vraag_id)

    if request.method == "POST":
        gekozen_score = request.POST.get("antwoord")
        request.session[f"vraag_{vraag_id}"] = gekozen_score

        volgende = vraag_id + 1

        if Vraag.objects.filter(id=volgende).exists():
            return redirect('vraag', vraag_id=volgende)
        else:
            return redirect('resultaat')

    return render(request, "vragenlijst/vraag.html", {"question": vraag})

def resultaat_view(request):
    totaal = 0
    for vraag in Vraag.objects.all():
        score = request.session.get(f"vraag_{vraag.id}")
        if score:
            totaal += int(score)

    return render(request, "vragenlijst/resultaat.html", {"score": totaal})
>>>>>>> 22104d4f53c509bc5bdf8a0a51a753922e7d6d7d

from django.db import models

class Vraag(models.Model):
    question_text = models.CharField(max_length=200)
    pub_date = models.DateTimeField('date published')

    def __str__(self):
        return self.question_text

class Choice(models.Model):
    vraag = models.ForeignKey(Vraag, on_delete=models.CASCADE)
    choice_text = models.CharField(max_length=200)
    punten = models.IntegerField(default=0)

    def __str__(self):
        return self.choice_text
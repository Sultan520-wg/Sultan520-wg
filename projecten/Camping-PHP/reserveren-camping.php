<!DOCTYPE html>
<html lang="nl">
<head>
    <meta charset="UTF-8">
    <title>Reserveren</title>
</head>
<body style="font-family: Arial; margin: 40px;">

<h1>Reservering maken</h1>

<form action="verwerk-reservering.php" method="POST">

    Naam: <br>
    <input type="text" name="naam" required><br><br>

    Email: <br>
    <input type="email" name="email" required><br><br>

    Aankomstdatum: <br>
    <input type="date" name="aankomst" required><br><br>

    Vertrekdatum: <br>
    <input type="date" name="vertrek" required><br><br>

    Personen: <br>
    <input type="number" name="personen" min="1" required><br><br>

    Opmerkingen: <br>
    <textarea name="opmerkingen"></textarea><br><br>

    <button type="submit">Reserveren</button>

</form>

</body>
</html>
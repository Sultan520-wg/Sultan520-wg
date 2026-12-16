<?php
session_start();

if (!isset($_SESSION['admin_logged_in'])) {
    header("Location: login.php");
    exit;
}
?>
<h1>Welkom beheerder</h1>
<p>Hier kun je reserveringen beheren.</p>

<a href="logout.php">Uitloggen</a><!DOCTYPE html>
<html lang="nl">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Camping De Sultan</title>
</head>

<body style="font-family: Arial; margin: 40px;">

<h1>Welkom bij Camping De Sultan</h1>
<p>Geniet van rust, natuur en vrijheid op onze prachtige camping.</p>

<a href="reserveren-camping.php"
   style="padding: 10px 20px; background: green; color: white; text-decoration: none; border-radius: 5px;">
    Reserveer nu
</a>

</body>
</html>

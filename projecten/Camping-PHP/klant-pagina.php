<?php
session_start();

if (!isset($_SESSION['klant'])) {
    header("Location: klant-login.php");
    exit;
}
?>

<!DOCTYPE html>
<html>
<head>
    <title>Klant Pagina</title>
</head>
<body>

<h1>Welkom, <?php echo $_SESSION['klant']; ?>!</h1>
<p>Hier komt jouw klantinformatie.</p>

<a href="klant-logout.php">Uitloggen</a>

</body>
</html>
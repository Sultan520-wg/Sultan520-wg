<?php
include 'db.php';

$naam = $_POST['naam'];
$email = $_POST['email'];
$aantal_personen = $_POST['aantal_personen'];
$datum = $_POST['datum'];
$tijd = $_POST['tijd'];

$sql = "INSERT INTO reserveren (naam, email, `aantal_personen`, datum, tijd)
        VALUES ('$naam', '$email', '$aantal_personen', '$datum', '$tijd')";

if ($conn->query($sql) === TRUE) {
    header("Location: bedankt.php?type=reservering");
    exit;

} else {
    echo "Fout bij opslaan: " . $conn->error;
}
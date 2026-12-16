<?php
include 'db.php';

$naam = $_POST['naam'];
$email = $_POST['email'];
$bericht = $_POST['bericht'];

$sql = "INSERT INTO berichten (naam, email, bericht)
        VALUES ('$naam', '$email', '$bericht')";

if ($conn->query($sql) === TRUE) {
    header("Location: bedankt.php?type=bericht");
    exit;
} else {
    echo "Fout bij opslaan: " . $conn->error;
} ?>
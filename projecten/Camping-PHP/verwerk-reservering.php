<?php
require 'database-camping.php';

$id = $_POST['id'];
$naam = $_POST['naam'];
$email = $_POST['email'];
$aankomst = $_POST['aankomst'];
$vertrek = $_POST['vertrek'];
$personen = $_POST['personen'];
$opmerkingen = $_POST['opmerkingen'];

$sql = "UPDATE reserveringen 
        SET naam='$naam', email='$email', aankomst='$aankomst', vertrek='$vertrek', personen='$personen', opmerkingen='$opmerkingen'
        WHERE id=$id";

$conn->query($sql);

header("Location: admin-camping.php");
exit;
?>
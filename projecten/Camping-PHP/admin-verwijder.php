<?php
require 'database-camping.php';

$id = $_GET['id'];

$conn->query("DELETE FROM reserveringen WHERE id=$id");

header("Location: admin-camping.php");
exit;
?>
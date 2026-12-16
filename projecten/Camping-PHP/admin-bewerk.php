<?php
session_start();
if (!isset($_SESSION['admin_logged_in'])) {
    header("Location: login.php");
    exit;
}

require 'database-camping.php';

$id = $_GET['id'];
$result = $conn->query("SELECT * FROM reserveringen WHERE id=$id");
$data = $result->fetch_assoc();
?>

<h1>Reservering bewerken</h1>

<form method="POST" action="admin-bewerk-verwerk.php">
    <input type="hidden" name="id" value="<?php echo $data['id']; ?>">

    Naam: <br>
    <input type="text" name="naam" value="<?php echo $data['naam']; ?>"><br><br>

    Email: <br>
    <input type="email" name="email" value="<?php echo $data['email']; ?>"><br><br>

    Aankomst: <br>
    <input type="date" name="aankomst" value="<?php echo $data['aankomst']; ?>"><br><br>

    Vertrek: <br>
    <input type="date" name="vertrek" value="<?php echo $data['vertrek']; ?>"><br><br>

    Personen: <br>
    <input type="number" name="personen" value="<?php echo $data['personen']; ?>"><br><br>

    Opmerkingen: <br>
    <textarea name="opmerkingen"><?php echo $data['opmerkingen']; ?></textarea><br><br>

    <button type="submit">Opslaan</button>
</form>
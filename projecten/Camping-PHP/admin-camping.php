<?php
session_start();
if (!isset($_SESSION['admin_logged_in'])) {
    header("Location: login.php");
    exit;
}

require 'database-camping.php';

$result = $conn->query("SELECT * FROM reserveringen");
?>

<h1>Reserveringen beheren</h1>

<table border="1" cellpadding="10" cellspacing="0">
    <tr>
        <th>ID</th>
        <th>Naam</th>
        <th>Email</th>
        <th>Aankomst</th>
        <th>Vertrek</th>
        <th>Personen</th>
        <th>Acties</th>
    </tr>

    <?php
    while ($row = $result->fetch_assoc()) {
        echo "<tr>";
        echo "<td>".$row['id']."</td>";
        echo "<td>".$row['naam']."</td>";
        echo "<td>".$row['email']."</td>";
        echo "<td>".$row['aankomst']."</td>";
        echo "<td>".$row['vertrek']."</td>";
        echo "<td>".$row['personen']."</td>";
        echo "<td>
            <a href='admin-bewerk.php?id=".$row['id']."'>Bewerken</a> |
            <a href='admin-verwijder.php?id=".$row['id']."'>Verwijderen</a>
          </td>";
        echo "</tr>";
    }
    ?>
</table>
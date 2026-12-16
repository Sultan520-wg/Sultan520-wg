<?php
include 'db.php';

$result = $conn->query("SELECT * FROM reserveren ORDER BY datum DESC");
?>

<h2>Ontvangen reserveringen</h2>

<table border="1" cellpadding="10">
    <tr>
        <th>Naam</th>
        <th>Email</th>
        <th>Aantal personen</th>
        <th>Datum</th>
        <th>Tijd</th>
    </tr>

    <?php while ($row = $result->fetch_assoc()): ?>
        <tr>
            <td><?= $row['naam'] ?></td>
            <td><?= $row['email'] ?></td>
            <td><?= $row['aantal_personen'] ?></td>
            <td><?= $row['datum'] ?></td>
            <td><?= $row['tijd'] ?></td>
        </tr>
    <?php endwhile; ?>
</table>
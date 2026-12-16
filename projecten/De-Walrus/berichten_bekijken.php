<?php
include 'db.php';

$result = $conn->query("SELECT * FROM berichten order by id desc");
?>

<h2>Ontvangen berichten</h2>

<table border="1" cellpadding="10">
    <tr>
        <th>Naam</th>
        <th>Email</th>
        <th>Bericht</th>

    </tr>

    <?php while ($row = $result->fetch_assoc()): ?>
        <tr>
            <td>
                <?= $row['naam'] ?>
            </td>
            <td>
                <?= $row['email'] ?>
            </td>

            </td>
            <td>
                <?= $row['bericht'] ?>
            </td>

        </tr>
    <?php endwhile; ?>

</table>
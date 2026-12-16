<?php

$servername = "localhost";
$username = "root";
$password = getenv('DB_PASSWORD');
$dbname = "sultan";

$conn = mysqli_connect($servername, $username, $password, $dbname);
if (!$conn) {
    die("DB-verbinding mislukt: " . mysqli_connect_error());
}

mysqli_set_charset($conn, "utf8mb4");

// Query om menukaartgegevens op te halen
$sql = "SELECT * FROM agenda";
$result = mysqli_query($conn, $sql);
if (!$result) {
    die("Query-fout: " . mysqli_error($conn));
}
?>

<!DOCTYPE html>
<html lang="nl">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>Menukaart</title>
    <style>
        * {
            box-sizing: border-box;
        }

        body {
            font-family: Arial, sans-serif;
            margin: 0;
            padding: 20px;
            background: #b60ebfff;
            color: #222;
        }

        h1 {
            text-align: center;
            margin-bottom: 30px;
            color: #fff;
        }

        .row {
            background: #fff;
            border: 1px solid #eee;
            border-radius: 10px;
            margin-bottom: 15px;
            overflow: hidden;
            box-shadow: 0 2px 5px rgba(0,0,0,0.05);
        }

        .column {
            float: left;
            width: 50%;
            padding: 15px;
        }

        .column.left {
            background: #f7f7f7;
            border-right: 1px dashed #e5e5e5;
        }

        .column.right {
            background: #fcfcfc;
            text-align: center;
            font-size: 2em;
            font-weight: bold;
            color: #ff9800;
        }

        .row:after {
            content: "";
            display: table;
            clear: both;
        }

        h2 {
            margin: 0 0 8px;
            font-size: 18px;
        }

        p {
            margin: 0;
            color: #555;
        }

        .no-comment {
            font-style: italic;
            color: #999;
        }
    </style>
</head>
<body>

<h1>Menukaart</h1>

<?php
if (mysqli_num_rows($result) == 0) {
    echo '<p style="color:white;">Er zijn nog geen items op de menukaart.</p>';
} else {
    while ($row = mysqli_fetch_assoc($result)) {
        ?>
        <div class="row">
            <div class="column left">
                <h2><?= htmlspecialchars($row) ?></h2>
                <p>
                    <?= !empty(trim($row['omschrijving'])) 
                        ? nl2br(htmlspecialchars($row['Beschrijving'])) 
                        : '<span class="no-comment">Geen beschrijving beschikbaar.</span>' ?>
                </p>
            </div>
            <div class="column right">
                €<?= number_format($row, 2, ',', '.') ?>
            </div>
        </div>
        <?php
    }
}
mysqli_close($conn);
?>

</body>
</html>
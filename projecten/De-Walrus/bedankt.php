<?php
$type = $_GET["type"] ?? "";
const BERICHT = "Bedankt voor uw bericht";
const RESERVERING = "Bedankt voor uw reservering, we zien u graag snel te gemoet.";
const STANDAARD = "Standaard bedankbericht";
?>
<link rel="stylesheet" href="style.css">
<!DOCTYPE html>
<html lang="en">

<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Bedankt</title>
    <header>
        <nav>
            <button onclick="location.href='index.html'">Home🏠</button>
            <button onclick="location.href='over.html'">Over ons🙋‍♂️</button>
            <button onclick="location.href='reserveren.html'">Reserveren🤳</button>
            <button onclick="location.href='contact.html'">Contact📞</button>
            <button onclick="location.href='menu.php'">Menu🍱🍔</button>
            <button onclick="location.href = ' Arrangementen.html '"> Arrangementen⛵
                <button onclick="location.href = 'Werken Bij Ons.html'"> Werken👨‍🍳 </button>
                <button onclick="location.href = 'zakelijk.html'">Zakelijk👔</button>
        </nav>
    </header>
    <link rel="stylesheet" href="style.css">
</head>
<section class="reserveren">


    <body>

        <h1>Bedankt</h1>
        <p style="text-align: center;">
            <?php
            $type = $_GET['type'] ?? '';
            switch ($type) {
                case 'bericht':
                    echo BERICHT;
                    break;
                case 'reservering':
                    echo RESERVERING;
                    break;
                default:
                    echo STANDAARD;
                    break;
            }

            ?>
        </p>
    </body>
</section>

</html>
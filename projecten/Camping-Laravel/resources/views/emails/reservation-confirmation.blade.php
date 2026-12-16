<!doctype html>
<html lang="nl">
<head>
    <meta charset="utf-8">
    <title>Bevestiging reservering</title>
</head>
<body style="font-family: Arial, sans-serif; color: #17201f; line-height: 1.5;">
    <h1 style="color: #273d3a;">Bedankt voor je reservering</h1>

    <p>Beste {{ $reservation->name }},</p>

    <p>
        We hebben je reservering ontvangen. Hieronder vind je de gegevens van je reservering.
    </p>

    <table style="border-collapse: collapse; width: 100%; max-width: 600px;">
        <tr>
            <td style="border: 1px solid #d7dfdc; padding: 8px;"><strong>Aankomst</strong></td>
            <td style="border: 1px solid #d7dfdc; padding: 8px;">{{ $reservation->arrival_date }}</td>
        </tr>
        <tr>
            <td style="border: 1px solid #d7dfdc; padding: 8px;"><strong>Vertrek</strong></td>
            <td style="border: 1px solid #d7dfdc; padding: 8px;">{{ $reservation->departure_date }}</td>
        </tr>
        <tr>
            <td style="border: 1px solid #d7dfdc; padding: 8px;"><strong>Aantal personen</strong></td>
            <td style="border: 1px solid #d7dfdc; padding: 8px;">{{ $reservation->persons }}</td>
        </tr>
        <tr>
            <td style="border: 1px solid #d7dfdc; padding: 8px;"><strong>Campingplek</strong></td>
            <td style="border: 1px solid #d7dfdc; padding: 8px;">{{ $reservation->type }}</td>
        </tr>
        <tr>
            <td style="border: 1px solid #d7dfdc; padding: 8px;"><strong>Prijs</strong></td>
            <td style="border: 1px solid #d7dfdc; padding: 8px;">&euro;{{ number_format((float) $reservation->price, 2, ',', '.') }}</td>
        </tr>
        @if ($reservation->notes)
            <tr>
                <td style="border: 1px solid #d7dfdc; padding: 8px;"><strong>Opmerking</strong></td>
                <td style="border: 1px solid #d7dfdc; padding: 8px;">{{ $reservation->notes }}</td>
            </tr>
        @endif
    </table>

    <p>
        We nemen contact met je op als er nog vragen zijn over je reservering.
    </p>

    <p>Met vriendelijke groet,<br>Camping De Dennen</p>
</body>
</html>

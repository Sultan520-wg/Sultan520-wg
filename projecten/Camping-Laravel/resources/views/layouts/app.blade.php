<!DOCTYPE html>
<html lang="nl">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>{{ $title ?? 'Dashboard' }}</title>
</head>
<body style="background:#ECF0EE; margin:0; font-family:sans-serif;">

<div class="content-block" style="max-width:1100px; margin:60px auto;">
    <a href="/reservations" class="admin-btn">Reserveringen</a>

    {{$slot}}

</div>

</body>
</html>

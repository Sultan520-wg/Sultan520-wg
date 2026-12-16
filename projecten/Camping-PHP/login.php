<?php


session_start();

// vaste inloggegevens (later kunnen we dit in database zetten)
$admin_user = "admin";

$admin_pass = getenv('CAMPING_ADMIN_PASSWORD');
if (!$admin_pass) { http_response_code(503); exit('Stel CAMPING_ADMIN_PASSWORD in.'); }

if (isset($_POST['login'])) {
    $user = $_POST['username'];
    $pass = $_POST['password'];

    if ($user === $admin_user && $pass === $admin_pass) {
        $_SESSION['admin_logged_in'] = true;
        header("Location: admin-camping.php");
        exit;
    } else {
        $error = "Onjuiste gebruikersnaam of wachtwoord";
    }
}
?>

<!DOCTYPE html>
<html>
<head>
    <title>Admin Login</title>
</head>
<body>

<h2>Beheerder Login</h2>

<form method="POST">
    Gebruikersnaam: <input type="text" name="username" required><br><br>
    Wachtwoord: <input type="password" name="password" required><br><br>
    <button type="submit" name="login">Inloggen</button>
</form>

<?php if (isset($error)) echo "<p style='color:red;'>$error</p>"; ?>

</body>
</html>

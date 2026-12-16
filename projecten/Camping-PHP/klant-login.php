<?php
session_start();

$admin_user = "admin";

$admin_pass = getenv('CAMPING_ADMIN_PASSWORD');
if (!$admin_pass) { http_response_code(503); exit('Stel CAMPING_ADMIN_PASSWORD in.'); }

if (isset($_POST['login'])) {
    if ($_POST['username'] === $admin_user && $_POST['password'] === $admin_pass) {
        $_SESSION['admin_logged_in'] = true;
        header("Location: admin-camping.php");
        exit;
    } else {
        $error = "Onjuiste gegevens";
    }
}
?>

<!DOCTYPE html>
<html>
<head><title>Admin Login</title></head>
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
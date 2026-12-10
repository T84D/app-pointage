<!DOCTYPE html>
<html lang="fr">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Accueil | Pointage</title>
    <style>
        :root {
            color-scheme: light;
            font-family: Arial, sans-serif;
        }

        * {
            box-sizing: border-box;
        }

        body {
            margin: 0;
            min-height: 100vh;
            display: grid;
            place-items: center;
            background: #f4f7fb;
            color: #1f2937;
        }

        main {
            width: min(90%, 520px);
            padding: 40px;
            text-align: center;
            background: white;
            border-radius: 16px;
            box-shadow: 0 10px 30px rgba(31, 41, 55, 0.12);
        }

        h1 {
            margin-top: 0;
        }

        .actions {
            display: flex;
            justify-content: center;
            gap: 12px;
            margin-top: 24px;
            flex-wrap: wrap;
        }

        .button {
            display: inline-block;
            padding: 12px 18px;
            border-radius: 8px;
            background: #2563eb;
            color: white;
            text-decoration: none;
            font-weight: bold;
        }

        .button.secondary {
            background: #475569;
        }
    </style>
</head>
<body>
    <main>
        <h1>Bienvenue</h1>
        <p>Gestion simple et efficace des pointages.</p>
        <div class="actions">
            <a class="button" href="pointer.php">Pointer</a>
            <a class="button secondary" href="historique.php">Historique</a>
        </div>
    </main>
</body>
</html>

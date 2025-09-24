#!/bin/sh

APP_PATH="/var/www/html"
cd "$APP_PATH" || { echo "❌ Caminho não encontrado: $APP_PATH"; exit 1; }

# 1. Copiar .env se não existir
if [ ! -f .env ]; then
  echo "📄 .env não encontrado. Copiando de .env.example..."
  cp .env.example .env
else
  echo "✅ .env já existe. Pulando cópia."
fi

# 2. Autoload
if [ ! -f vendor/autoload.php ]; then
  echo "📦 Autoload não encontrado. Executando composer install..."
  composer install
else
  echo "✅ vendor/autoload.php já existe. Pulando composer install."
fi

# 3. APP_KEY
if ! grep -q "^APP_KEY=" .env || [ -z "$(grep "^APP_KEY=" .env | cut -d '=' -f2-)" ]; then
  echo "🔑 APP_KEY ausente ou vazio no .env. Gerando..."
  php artisan key:generate --force
else
  echo "✅ APP_KEY já configurado."
fi

# 4. Remover APP_KEY do ambiente se vazio
if [ -z "$APP_KEY" ]; then
  echo "🧹 APP_KEY do ambiente está vazio. Removendo para priorizar .env..."
  unset APP_KEY
fi

# 5. npm install
if [ ! -d node_modules ]; then
  echo "📦 node_modules não encontrado. Executando npm install..."
  npm install
else
  echo "✅ node_modules já existe. Pulando npm install."
fi

# 6. Migrations
php artisan migrate --seed

# 7. npm build
echo "⚙️ Executando npm run build..."
npm run build

# 8. Finalmente, iniciar php-fpm
echo "🚀 Iniciando php-fpm..."
exec php-fpm -F

#!/bin/bash

# Detiene el script si se produce algún error
set -euo pipefail

# Sitúa el script en la raíz del proyecto
cd "$(dirname "$0")/.."

# Comprueba que existe el fichero de configuración
if [ ! -f .env ]; then
    echo "Error: no existe el fichero .env"
    exit 1
fi

# Lee y exporta las variables del fichero .env
set -a
source .env
set +a

# Comprueba que están definidas las variables necesarias
: "${WP_URL:?Falta WP_URL en .env}"
: "${WP_TITLE:?Falta WP_TITLE en .env}"
: "${WP_ADMIN_USER:?Falta WP_ADMIN_USER en .env}"
: "${WP_ADMIN_PASS:?Falta WP_ADMIN_PASS en .env}"
: "${WP_ADMIN_EMAIL:?Falta WP_ADMIN_EMAIL en .env}"

# Ejecuta WP-CLI en un contenedor temporal indicando la URL del diario
wp() {
    docker compose run --rm -T wpcli wp --url="$WP_URL" "$@"
}

# Instala WordPress solamente si todavía no está instalado
if ! wp core is-installed; then

    echo "Instalando WordPress..."

    wp core install \
        --url="$WP_URL" \
        --title="$WP_TITLE" \
        --admin_user="$WP_ADMIN_USER" \
        --admin_password="$WP_ADMIN_PASS" \
        --admin_email="$WP_ADMIN_EMAIL" \
        --skip-email

    # Indica que es la primera instalación
    NUEVA_INSTALACION=1

else

    echo "WordPress ya está instalado."
    NUEVA_INSTALACION=0

fi

# Configura siempre los ajustes generales del diario
echo "Configurando los ajustes de WordPress..."

wp language core install es_ES --activate
wp option update timezone_string 'Europe/Madrid'
wp option update date_format 'j \d\e F \d\e Y'
wp option update time_format 'H:i'
wp option update start_of_week 1
wp option update blogname "$WP_TITLE"
wp option update blogdescription 'Excedentes del Valle del Jerte, sin desperdicio'

# Configura los enlaces permanentes y la visibilidad
wp rewrite structure '/%postname%/'
wp option update blog_public 0

# Configura los comentarios y desactiva los pingbacks y trackbacks
wp option update comment_moderation 1
wp option update default_ping_status closed
wp option update default_pingback_flag 0
wp option update users_can_register 0

# Configura la apariencia del diario
echo "Configurando la apariencia..."

if ! wp theme is-installed twentytwentyfive; then
    wp theme install twentytwentyfive
fi

# Activa el tema Twenty Twenty-Five
wp theme activate twentytwentyfive

# Elimina los demás temas instalados
for tema in $(wp theme list --field=name); do
    if [ "$tema" != "twentytwentyfive" ]; then
        wp theme delete "$tema"
    fi
done

# Elimina los plugins Akismet y Hello Dolly si están instalados
for plugin in akismet hello; do
    if wp plugin is-installed "$plugin"; then
        wp plugin delete "$plugin"
    fi
done

# Crea el contenido solamente durante la primera instalación
if [ "$NUEVA_INSTALACION" -eq 1 ]; then

    echo "Creando las categorías, la página y las entradas..."

    # Elimina la entrada y la página de ejemplo de WordPress
    wp post delete 1 2 --force

    # Crea las categorías del diario
    wp term create category Noticias --slug=noticias
    wp term create category Recetas --slug=recetas
    wp term create category Productores --slug=productores

    # Crea y publica la página Quiénes somos
    wp post create \
        --post_type=page \
        --post_title='Quiénes somos' \
        --post_name=quienes-somos \
        --post_status=publish \
        --post_content='NovaHarvest es una cooperativa agrícola del Valle del Jerte que conecta a los productores con las personas interesadas en aprovechar sus excedentes. Publicamos los productos disponibles para evitar que la fruta y otros cultivos se desperdicien. Los compradores pueden consultar los excedentes y solicitar avisos cuando haya productos que les interesen. Trabajamos junto a los productores de la comarca para dar una segunda oportunidad a los alimentos.'

    # Obtiene el identificador de la categoría Noticias mediante su slug
    CATEGORIA_NOTICIAS=$(wp term get category noticias --by=slug --field=term_id)

    # Crea y publica la entrada sobre la campaña de la cereza
    wp post create \
        --post_title='Arranca la campaña de la cereza' \
        --post_name=arranca-la-campana-de-la-cereza \
        --post_status=publish \
        --post_category="$CATEGORIA_NOTICIAS" \
        --post_content='La cooperativa NovaHarvest inicia la campaña de la cereza en el Valle del Jerte. Los productores preparan la recogida de la Picota y publicarán los excedentes disponibles para que puedan aprovecharse.'

    # Obtiene el identificador de la categoría Recetas mediante su slug
    CATEGORIA_RECETAS=$(wp term get category recetas --by=slug --field=term_id)

    # Crea y publica la entrada sobre la receta
    wp post create \
        --post_title='Mermelada de cereza para aprovechar la fruta madura' \
        --post_name=mermelada-de-cereza \
        --post_status=publish \
        --post_category="$CATEGORIA_RECETAS" \
        --post_content='Cuando la cereza está muy madura, una buena opción es preparar mermelada casera. Así aprovechamos la fruta que no se vende a tiempo y evitamos desperdiciarla.'

    # Obtiene el identificador de la categoría Productores mediante su slug
    CATEGORIA_PRODUCTORES=$(wp term get category productores --by=slug --field=term_id)

    # Crea y publica la entrada sobre los productores
    wp post create \
        --post_title='Huerta Los Castaños: tres generaciones en Cabezuela' \
        --post_name=huerta-los-castanos \
        --post_status=publish \
        --post_category="$CATEGORIA_PRODUCTORES" \
        --post_content='Huerta Los Castaños mantiene una tradición agrícola de tres generaciones en Cabezuela del Valle. Su experiencia ayuda a conservar el trabajo del campo y a ofrecer productos de calidad.'

fi

# Indica que la instalación y configuración han terminado
echo "WordPress está instalado y configurado correctamente."

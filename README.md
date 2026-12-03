# Event Schedule Builder

Genera un sitio estático con el programa de un evento a partir de un XLSX o de Google Sheets, sin Rails ni una base de datos.

## Prueba con el ejemplo

Puedes clonar el repositorio o descargarlo con **Code → Download ZIP**. Desde la carpeta del proyecto, con Ruby y Bundler instalados:

```sh
bundle install
bundle exec ruby bin/build test/fixtures/program.xlsx
```

Abre `dist/index.html` en el navegador. El XLSX de prueba contiene datos sintéticos: un acto, una preparación y una actividad previa.

## Genera tu propio programa

Edita [`config/program.rb`](config/program.rb) para definir el título, los días, los nombres de las hojas y las columnas de tu evento. La configuración incluida funciona tanto con el XLSX de prueba como con la hoja de la Ultreya.

```sh
bundle exec ruby bin/build programa.xlsx
```

También puedes pegar el enlace que copias del navegador (sustituye `ID_DE_LA_HOJA` por el ID real):

```sh
bundle exec ruby bin/build 'https://docs.google.com/spreadsheets/d/ID_DE_LA_HOJA/edit#gid=0'
```

El build descarga todas las pestañas del libro a un XLSX temporal; no limita la descarga al `gid` del enlace. Si Google requiere iniciar sesión, descarga el XLSX desde el navegador y usa el archivo local. La fecha de guardado corresponde a la modificación del archivo local o a la descarga si usaste una URL. El navegador la muestra en la zona horaria del dispositivo; sin JavaScript se muestra en UTC. Esto no cambia los horarios de las actividades.

## Comparte la copia generada

Comparte `dist/` completa, incluidos los estilos y scripts. Quien la reciba puede abrir `index.html` sin instalar Ruby ni tener acceso a la hoja de cálculo. Si guardas el sitio en un repo separado, copia **el contenido de `dist/` a la raíz** de ese repo. `dist/` no se versiona en el repositorio del generador.

## Organización del código

- `lib/spreadsheet.rb`: `Spreadsheet.read_program(path, config:)` devuelve un objeto `Spreadsheet::Program` con sus días, actividades y fecha de guardado, sin guardar un archivo intermedio.
- `config/program.rb`: `Site::CONFIG` agrupa las pestañas del XLSX por día. El orden de `program.day` define el orden de los días en el sitio. El filtro muestra los tipos en el orden en que aparecen en el programa. El nombre declarado en `program.schema` es también el texto de la opción.
- `lib/site/index_page.rb`: página del programa en Phlex, que usa `lib/site/activity_list.rb` para la lista de cada día.
- `templates/sw.js.erb`: plantilla del service worker.
- `assets/`: CSS y JavaScript que el build copia a `dist/`.

## Leer un XLSX con otra configuración

```ruby
require_relative "lib/spreadsheet"

config = Spreadsheet.configure do |program|
  program.title "Programa de talleres"

  workshop = program.schema("Talleres") do
    title "Tema"
    time "Horario", required: true
    field "Materiales", as: "Qué llevar"
  end

  program.day "Viernes 20" do
    sheet "Talleres del viernes", schema: workshop
  end

  program.day "Sábado 21" do
    sheet "Talleres del sábado", schema: workshop
  end
end

Spreadsheet.read_program("programa.xlsx", config: config)
```

`program.title` es el título de la página y de la pestaña del navegador. Si no se declara, se usa el título genérico del idioma («Programa» en español). Dentro de un esquema, `title` es la columna obligatoria del título de cada actividad.

`program.locale "en"` cambia el idioma de la interfaz a inglés; si se omite, se usa español (`"es"`). Los textos comunes están en `config/locales/`. El título que declares, los días, los nombres de los tipos y el contenido del XLSX no se traducen.

Dentro de cada `program.day`, `sheet` usa el nombre exacto de la pestaña del XLSX. El nombre del día se declara aparte; no se infiere del nombre de la hoja. Los días sin actividades no se muestran.

`time`, `number` y `field` son opcionales; `required: true` exige que exista el encabezado, no que cada celda esté llena. Sin `as:`, un `field` conserva el nombre de su columna. `show_type: true` muestra el nombre del tipo en la línea del horario y número, encima del título de la actividad. El build usa `Site::CONFIG` tanto para un XLSX local como para uno descargado de Google Sheets.

Para destacar las filas de un esquema, declara `tone: "blue"` o `tone: "amber"`. Sin `tone:`, la fila usa el estilo normal. Los colores de cada tono se definen en `assets/styles.css`, independientemente del tipo de actividad.

## Consulta sin conexión

Publica `dist/` por HTTPS, o sírvelo por `localhost` para probar: `python3 -m http.server --bind 127.0.0.1 --directory dist 8000`. Visita `http://localhost:8000` y espera a que aparezca **Disponible sin conexión**. Después puedes recargar el programa sin red.

El navegador guarda el HTML y sus recursos cuando registra el service worker. En la siguiente visita con conexión, el navegador busca una nueva versión. Si encuentra una, se activa cuando se cierran las pestañas que siguen usando la anterior. Una descarga incompleta no reemplaza la copia ya guardada. El almacenamiento depende del navegador: si se borra, hay que volver a visitar el sitio con conexión.

Al abrir `dist/index.html` directamente con `file://`, no hay service worker: los archivos ya son locales y no se necesita conexión.

## Pruebas

```sh
bundle exec ruby -e 'Dir["test/*_test.rb"].sort.each { |file| require_relative file }'
```

<div align="center">

# 🏔️ Amauta

### Herramientas con IA para el aula rural del Perú

*Amauta (del quechua): el sabio, el maestro.*

[![App web](https://img.shields.io/badge/App_web-Vercel-000000?style=for-the-badge&logo=vercel)](https://web-oz32ofscr-larpers404.vercel.app/)
[![Presentación](https://img.shields.io/badge/Presentación-DevFest_2026-1a5d3a?style=for-the-badge&logo=google)](https://amauta-ppt.vercel.app/)

![Flutter](https://img.shields.io/badge/Flutter-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-0175C2?logo=dart&logoColor=white)
![Gemini](https://img.shields.io/badge/Gemini-8E75B2?logo=googlegemini&logoColor=white)
![Gemma](https://img.shields.io/badge/Gemma-4285F4?logo=google&logoColor=white)
![ODS 4](https://img.shields.io/badge/ODS_4-Educación_de_calidad-C5192D)

**Hackathon DevFest Lima 2026 · GDG Lima**
Tracks: **IA para Impacto Social** · **Agentes de IA y Automatización**

</div>

---

## 📌 El problema

Los docentes de las zonas rurales del Perú suelen trabajar en escuelas **unidocentes o multigrado**, donde una sola persona atiende varios grados a la vez. Preparar evaluaciones adecuadas al grado, al curso y al contexto de sus estudiantes, planificar temarios y hacer seguimiento del avance se suma a una carga que ya es alta. Además, el material disponible pocas veces está adaptado a la realidad local.

## 💡 La solución

**Amauta** es una app en Flutter que ayuda al **docente** (o a la UGEL) con una cadena de **agentes de IA** basada en Gemini y Gemma.

Los estudiantes **no necesitan ningún dispositivo**: el resultado son **exámenes en PDF listos para imprimir**, uno por grado, más la clave y el solucionario para el docente.

> **La UGEL personaliza todo.** Cada UGEL tiene su propio espacio con el contexto de su zona, y los resultados se adaptan a esa realidad.

---

## ✨ Funciones

| Módulo | Qué hace |
|---|---|
| 📝 **Exámenes** | Elige el nivel, **uno o varios grados a la vez**, el área curricular (CNEB) y el tema. Genera un PDF por grado y un PDF con la clave y el solucionario. |
| 📚 **Temarios y sílabos** | Planificación por unidades y semanas, con una competencia por unidad y actividades sugeridas. Se exporta a PDF. |
| 📊 **Seguimiento de alumnos** | Panel con el avance por curso y los alumnos en riesgo *(con datos de demostración ficticios)*. |
| 🏞️ **Espacio de la UGEL** | Perfil de la zona: contexto, estudiantes, edades, tipo de escuela, lengua materna, temas por reforzar, nivel de logro, recursos y fuentes propias. Incluye un **borrador de perfil con IA** que el docente puede editar. |
| 📂 **Mis exámenes** | Biblioteca persistente con un visor de PDF integrado para ver, compartir e imprimir. |

**Además:**
- 🔍 Selector de las **229 UGEL** del Perú, agrupadas por DRE y región, con buscador.
- 🎯 La IA **recomienda la dificultad, el número de preguntas y la duración** según el perfil de la UGEL. El docente acepta o ajusta.
- 🧒 Adaptación por nivel: en **Inicial**, consignas guiadas y orales; en **1.º y 2.º de primaria**, oraciones breves.
- 📴 **Modo local sin Gemini:** recomendaciones con un modelo local (k-NN) y un banco de reactivos incluido.
- 🌗 Modo claro y oscuro, con una identidad visual andina.

---

## 🤖 Cadena de agentes (Track 2)

No es un solo prompt: es un **sistema de agentes** que razona por etapas. Cada agente tiene su propia instrucción, su esquema de salida **JSON validado** y su modelo.

```mermaid
flowchart LR
    P[/Perfil de la UGEL<br/>+ solicitud/] --> A1
    A1["1 · Analista de contexto<br/><sub>Gemini</sub>"] --> A2
    A2["2 · Validador de fuentes<br/><sub>Gemma</sub>"] --> A3
    A3["3 · Procesador de información<br/><sub>Gemma</sub>"] --> A4
    A4["4 · Generador de preguntas<br/><sub>Gemini</sub>"] --> A5
    A5["5 · Validador pedagógico<br/><sub>Gemini</sub>"] --> A6
    A6["6 · Adaptador lingüístico<br/><sub>Gemma</sub>"] --> A7
    A7["7 · Maquetador<br/><sub>Gemini</sub>"] --> PDF[/📄 PDF por grado<br/>+ clave docente/]
```

| # | Agente | Modelo | Rol |
|---|---|---|---|
| 1 | Analista de contexto | Gemini | Propone la dificultad, el tiempo, la cantidad de preguntas y la distribución. |
| 2 | Validador de fuentes | Gemma | Evalúa la relevancia y la confianza de las fuentes (prioriza el CNEB y el MINEDU). No inventa citas. |
| 3 | Procesador de información | Gemma | Extrae la competencia, la capacidad, el desempeño y los contenidos por grado. |
| 4 | Generador de preguntas | Gemini | Redacta preguntas originales con su clave y su justificación. |
| 5 | Validador pedagógico | Gemini | Verifica las operaciones, que haya una sola respuesta correcta, la clave, el grado y posibles sesgos. |
| 6 | Adaptador lingüístico | Gemma | Ajusta el vocabulario y los ejemplos al contexto de la UGEL sin cambiar lo que se evalúa. |
| 7 | Maquetador | Gemini | Define el título, las instrucciones y la sección del examen. El código dibuja el PDF. |

- ⚡ **Modo rápido:** usa solo 4 agentes de Gemini para ahorrar solicitudes.
- 🔁 **Robustez:** reintentos con corrección, límites de uso y validación de cada respuesta.
- 👀 **Transparencia:** la pantalla muestra en vivo qué agente está trabajando y con qué modelo.

> 🧑‍🏫 **La IA asiste, el docente decide.** La clave incluye la nota *"Generado con IA; revisar antes de aplicar"*.

---

## 🇵🇪 Datos abiertos del Perú (Track 1)

- **229 UGEL** cargadas a partir de fuentes oficiales del MINEDU (directorio de DRE y UGEL).
- Áreas curriculares por nivel según el **Currículo Nacional de la Educación Básica (CNEB)**.
- Fuentes que sostienen la visión: **ESCALE**, **ECE**, la **Plataforma Nacional de Datos Abiertos** y el **INEI**.
- La app trabaja a nivel de UGEL e institución educativa y **no usa datos individuales de estudiantes**.

---

## 🏗️ Arquitectura

```mermaid
flowchart LR
    subgraph Cliente["📱 App Flutter (web / móvil)"]
        UI[Pantallas Material 3] --> PDFGen[Generador PDF<br/>pdf + printing]
        UI --> Hive[(Hive<br/>almacenamiento local)]
    end
    subgraph Servidor["🖥️ Servidor Dart local"]
        API["API /api/:agente"] --> Rate[Límite de solicitudes<br/>+ validación]
    end
    UI -- JSON --> API
    Rate -- clave en el servidor --> G[Gemini API]
    Rate --> M[Gemma]
```

- 🔐 **La clave de Gemini nunca llega al navegador.** La guarda el servidor Dart local (variable de entorno o Llavero de macOS).
- 🔗 Modo **compartir**: un enlace de invitación con cookie de sesión para mostrar la app en otro dispositivo de la red.
- 🧪 Pruebas en `test/` para el aula, el directorio, el formulario, los servicios de IA, el perfil, el planificador y el recorrido de la UGEL.

---

## 🚀 Cómo ejecutarlo

**Requisitos:** Flutter 3.50 o superior (Dart 3.14 o superior) y una clave de [Google AI Studio](https://aistudio.google.com/).

```bash
git clone https://github.com/jeffermejia-hub/AmautaAI.git
cd AmautaAI
flutter pub get
```

**Con IA (servidor local + Gemini):**

```bash
export GEMINI_API_KEY="tu_clave"      # PowerShell: $env:GEMINI_API_KEY="tu_clave"
flutter build web
dart run bin/amauta.dart              # abre http://localhost:52500
```

En macOS basta con hacer doble clic en `Amauta.command`, que guarda la clave en el Llavero. `Compartir.command` abre el modo compartir.

**Solo interfaz (modo local, sin IA):**

```bash
flutter run -d chrome
```

**Pruebas:**

```bash
flutter test
```

---

## 🌄 Pensado para zonas sin internet

| Nivel | Cómo llega al aula | Estado |
|---|---|---|
| 1 · Paquetes pregenerados | La UGEL genera los PDF donde hay conexión y los distribuye impresos, por USB o por WhatsApp. | ✅ Disponible |
| 2 · Sin conexión | Gemma corriendo en una laptop o tablet, con los datos del distrito descargados. | 🛣️ Hoja de ruta |
| 3 · En línea | La app completa con la cadena de agentes de Gemini y Gemma. | ✅ Disponible |

---

## 🛣️ Hoja de ruta

- [ ] Pilotos con docentes rurales reales.
- [ ] Modo sin conexión con Gemma local.
- [ ] Firebase: cuentas de docentes, datos por UGEL y reglas de acceso.
- [ ] Seguimiento con datos reales, con consentimiento y protección de datos de menores.
- [ ] Lenguas originarias (quechua, aimara, lenguas amazónicas) y EIB.
- [ ] Rúbricas, fichas de observación y evaluación formativa.
- [ ] Alianzas con UGEL piloto y con el MINEDU.

---

## 🧠 Cómo se construyó

El equipo no tenía experiencia previa en programación. Amauta se desarrolló con *vibe coding*: programar guiando a asistentes de IA como **Codex** y **Claude**. Es una prueba de que la IA también democratiza la creación de software.

---

<div align="center">

Hecho con 💚 para los docentes del Perú · **DevFest Lima 2026**

[App web](https://web-oz32ofscr-larpers404.vercel.app/) · [Presentación](https://amauta-ppt.vercel.app/)

</div>

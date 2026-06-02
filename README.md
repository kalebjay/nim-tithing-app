# Tithing Dashboard 2026 [CYBER-LINK v1.0]

A sleek, cyberpunk-themed tithing tracker built with **Nim** and the **Owlkettle** declarative UI framework (GTK4). This application allows users to log monthly income streams, automatically calculates rounded tithing goals (10%), and manages a running total of contributions.

## Features

- **Cyberpunk UI**: High-contrast dark theme with neon accents and obsidian backdrops.
- **Monthly Management**: Individual segments for all 12 months.
- **Income Tracking**: Log multiple inbound transactions per month with timestamps.
- **Persistence**: Data is automatically saved to and loaded from `tithing_data.json`.
- **Business Logic**: Separate logic module handles math and data serialization.

## Prerequisites

- Nim compiler.
- Owlkettle library.
- GTK4 and libadwaita development headers.

## Running the Application

To compile and run the application in one step, use the following command from the project root:

```bash
nim c -r tithing_app.nim
```
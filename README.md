# Mini TaskHub – Personal Task Tracker

A polished Flutter task tracking app with **Supabase** authentication and database, **Provider** state management, a dark/light theme toggle, and a premium UI with smooth animations.

![Flutter](https://img.shields.io/badge/Flutter-3.x-blue?logo=flutter)
![Dart](https://img.shields.io/badge/Dart-3.x-blue?logo=dart)
![Supabase](https://img.shields.io/badge/Supabase-Auth%20%2B%20DB-green?logo=supabase)
![Provider](https://img.shields.io/badge/State-Provider-purple)

---

## ✨ Features

### Core

- **Email/Password Authentication** via Supabase (sign up, log in, log out)
- **Task Management** – Add, delete, toggle, and **edit** tasks (stored in Supabase DB)
- **Responsive UI** matching the DayTask Figma design with sharp-edge styling
- **State Management** via Provider (`AuthProvider`, `TaskProvider`, `ThemeProvider`)

### UI/UX

- **Dark & Light Theme** – Toggle via Profile screen, preference persisted with SharedPreferences
- **Splash Screen** – Onboarding splash shown only to first-time users
- **Calendar Strip** – Horizontal scrollable date bar with magnification effect
- **Filter Tabs** – Switch between All Tasks, Completed, and Pending views
- **Smooth Animations** – Fade/slide page transitions, animated task deletion, staggered list entries
- **Pull-to-Refresh** and **Swipe-to-Delete** support
- **Profile Screen** – User info, task stats, theme toggle, and logout

### Technical

- **Clean Architecture** – Models, services, providers, and screens separated
- **Form Validation** – Reusable validators with String extension
- **Supabase Row Level Security (RLS)** – Users can only access their own tasks
- **JSON Serialization** – Task model with `fromJson()`, `toJson()`, `copyWith()`
- **Optimistic Updates** – Toggle and edit operations update UI immediately

---

## 📂 Folder Structure

```
lib/
├── main.dart                    # App entry point, Supabase init, Provider setup
├── app/
│   ├── theme.dart               # Dark & Light themes (colors, text styles, widgets)
│   ├── theme_provider.dart      # Theme state management + persistence
│   └── splash_screen.dart       # First-launch onboarding splash
├── auth/
│   ├── auth_provider.dart       # Auth state management (ChangeNotifier)
│   ├── auth_service.dart        # Supabase auth wrapper
│   ├── login_screen.dart        # Login UI
│   └── signup_screen.dart       # Sign-up UI
├── dashboard/
│   ├── add_task_dialog.dart     # Bottom sheet for creating tasks
│   ├── dashboard_screen.dart    # Dashboard: calendar strip, filter tabs, task list
│   ├── task_model.dart          # Task data model + JSON serialization
│   ├── task_provider.dart       # Task state management (ChangeNotifier)
│   └── task_tile.dart           # Reusable TaskTile custom widget
├── profile/
│   └── profile_screen.dart      # Profile: user info, stats, theme toggle, logout
├── services/
│   └── supabase_service.dart    # Supabase client singleton
└── utils/
    └── validators.dart          # Form validators (email, password, name, task title)
```

---

## 🚀 Setup Instructions

### Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install) (3.x or later)
- A [Supabase](https://supabase.com/) account (free tier works)

### 1. Clone the Repository

```bash
git clone https://github.com/YOUR_USERNAME/mini_taskhub.git
cd mini_taskhub
```

### 2. Install Dependencies

```bash
flutter pub get
```

### 3. Set Up Supabase

#### a) Create a Supabase Project

1. Go to [supabase.com](https://supabase.com/) and create a new project
2. Note your **Project URL** and **Anon Key** from Settings → API

#### b) Create the `tasks` Table

Open the **SQL Editor** in your Supabase dashboard and run:

```sql
-- Create tasks table
CREATE TABLE tasks (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE NOT NULL,
  title TEXT NOT NULL,
  is_completed BOOLEAN DEFAULT FALSE NOT NULL,
  created_at TIMESTAMPTZ DEFAULT now() NOT NULL
);

-- Enable Row Level Security
ALTER TABLE tasks ENABLE ROW LEVEL SECURITY;

-- Policy: Users can only SELECT their own tasks
CREATE POLICY "Users can view own tasks"
  ON tasks FOR SELECT
  USING (auth.uid() = user_id);

-- Policy: Users can only INSERT their own tasks
CREATE POLICY "Users can insert own tasks"
  ON tasks FOR INSERT
  WITH CHECK (auth.uid() = user_id);

-- Policy: Users can only UPDATE their own tasks
CREATE POLICY "Users can update own tasks"
  ON tasks FOR UPDATE
  USING (auth.uid() = user_id);

-- Policy: Users can only DELETE their own tasks
CREATE POLICY "Users can delete own tasks"
  ON tasks FOR DELETE
  USING (auth.uid() = user_id);
```

#### c) Configure Credentials

Create a `.env` file in the **project root**:

```env
SUPABASE_URL=https://your-project.supabase.co
SUPABASE_ANON_KEY=your-anon-key-here
```

> ⚠️ The `.env` file is git-ignored and will **not** be committed to version control.

### 4. Run the App

```bash
flutter run
```

---

## 🧠 State Management

This app uses **Provider** (`ChangeNotifier` pattern) for state management:

| Provider        | Responsibility                                       |
| --------------- | ---------------------------------------------------- |
| `AuthProvider`  | Login, sign-up, logout, session management           |
| `TaskProvider`  | CRUD operations on tasks (add, delete, edit, toggle) |
| `ThemeProvider` | Dark/light mode toggle + persistence                 |

All providers are scoped at the root via `MultiProvider` in `main.dart`.

---

## 🔥 Hot Reload vs Hot Restart

| Feature          | Hot Reload                                                          | Hot Restart                                                      |
| ---------------- | ------------------------------------------------------------------- | ---------------------------------------------------------------- |
| **What it does** | Injects updated source code into the running Dart VM                | Restarts the entire app from `main()`                            |
| **App state**    | **Preserved** – variables, form inputs, scroll position stay intact | **Lost** – everything resets to initial state                    |
| **Speed**        | Sub-second (~300ms)                                                 | A few seconds                                                    |
| **When to use**  | UI tweaks, widget changes, styling                                  | Logic changes, `initState` changes, `const` values, global state |
| **Shortcut**     | `r` in terminal / Save file in IDE                                  | `R` in terminal / Shift+restart in IDE                           |

**TL;DR**: Use **Hot Reload** for quick UI iterations. Use **Hot Restart** when you change constructors, `const` definitions, or initialization logic.

---

## 🧪 Testing

Run the Task model serialization tests:

```bash
flutter test
```

Tests cover:

- `fromJson()` – parsing Supabase JSON rows
- `toJson()` – generating insert-ready maps
- Default value handling (`is_completed` defaults to `false`)
- `copyWith()` – immutable updates
- Equality and `hashCode`
- `toString()` representation

---

## 🧩 Key Concepts Covered

| Concept             | Where                                                           |
| ------------------- | --------------------------------------------------------------- |
| UI/UX from Figma    | Login, Signup, Dashboard layouts                                |
| Auth (Supabase)     | `auth_service.dart`, `auth_provider.dart`                       |
| State Management    | Provider – `AuthProvider`, `TaskProvider`, `ThemeProvider`      |
| DB (Supabase)       | CRUD in `task_provider.dart` via `supabase_service.dart`        |
| Navigation          | `AuthGate` in `main.dart`, authenticated routes                 |
| Async Programming   | All Supabase calls (`Future`, `async`/`await`)                  |
| OOP & Functional    | `Task` model, service classes, extension methods                |
| Responsive Design   | Flexible layouts, `MediaQuery`, `Expanded`                      |
| Animations          | Fade/slide transitions, animated delete, calendar magnification |
| Extensions/Generics | `StringValidators` extension in `validators.dart`               |
| Tests               | Task model serialization tests in `widget_test.dart`            |
| Custom Widgets      | `TaskTile`, `_CalendarDayTile`, `_FilterTab`                    |
| Custom Themes       | `AppTheme` with dark + light themes                             |
| Hot Reload/Restart  | Explained above                                                 |
| REST & JSON         | Via Supabase client SDK (`fromJson`/`toJson`)                   |

---

## 🎨 Design

The UI is inspired by the **DayTask – Task Management App UI Kit** from Figma:

- **Dark Theme**: Deep charcoal background, teal-slate cards, gold/yellow accent
- **Light Theme**: Clean white/grey backgrounds, same gold accent for consistency
- **Font**: Inter (via Google Fonts)
- **Animations**: Fade/slide transitions, staggered list entries, animated task deletion
- **Sharp Edges**: All UI elements use zero border radius for a modern, bold look

---

## 🏁 Bonus Features Implemented

- ✅ **Task Editing** – Tap edit icon to update task title
- ✅ **Light/Dark Theme Toggle** – Persistent preference via SharedPreferences
- ✅ **Profile Screen** – User info, task statistics, theme toggle
- ✅ **Splash Screen** – First-launch onboarding
- ✅ **Calendar Strip** – Horizontal date picker with magnification effect
- ✅ **Filter Tabs** – Tasks / Completed / Pending with live counts

---

## 🛠 Tech Stack

| Technology        | Purpose                     |
| ----------------- | --------------------------- |
| Flutter / Dart    | Cross-platform UI framework |
| Supabase          | Auth + PostgreSQL database  |
| Provider          | State management            |
| SharedPreferences | Theme + splash persistence  |
| Google Fonts      | Inter font family           |

---

## 📄 License

This project is for educational/assessment purposes.

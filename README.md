# 🏆 AUCTION ARENA — Flutter Mobile App (Powered by Supabase)

Auction Arena is a real-time multiplayer sports auction application built with **Flutter 3.41+** and powered directly by **Supabase** (PostgreSQL, Auth, and Realtime Channels).

---

## 📱 Mobile Tech Stack
- **Framework**: Flutter 3.41+ / Dart 3.11+
- **Backend & Database**: Supabase (PostgreSQL + Auth + Realtime Broadcast & Postgres Changes)
- **Audio Engine**: Flutter TTS (Native device speech engine with 0MB asset weight)
- **Data Export**: CSV & Native System Share (SharePlus)
- **Design System**: Rich dark aesthetic with Gold (`#F2A623`) accents, Bebas Neue headings & Inter typography

---

## ⚡ Key Features
1. **Live 15-Second Bidding Engine**: Real-time timer countdown with pulsing critical warning state and dynamic budget increment buttons (+₹25 Lakhs, +₹50 Lakhs, +₹1 Crore).
2. **Audio Voice Announcer**: Automatic spoken announcements for lot numbers, player introductions, bids placed, "SOLD!" calls, and unsold passes.
3. **Multi-Room Lobby**: Host creates custom rooms with 6-digit codes; players join, choose team names, and toggle ready status.
4. **Smart Budget & Quota Constraints**: Enforces squad limits, overseas player caps, and remaining purse balances in real time.
5. **Two-Step Skip Vote**: Unanimous skip resolves lots without waiting for timer expiry.
6. **Unsold Re-Auction Round**: Teams nominate passed players for a high-intensity second chance round.
7. **AI Squad Evaluation**: Comprehensive post-auction analysis ranking teams (1 to N), scoring squads (0-100), predicting Best Playing XI, and identifying MVP picks vs biggest premiums.
8. **Export Rosters**: Share complete tournament results or individual team sheets via CSV / spreadsheet to any app or email.
9. **Comfortable App Size**: Built with zero bloated dependencies, leveraging device-native TTS and vector styling.

---

## 🚀 Quick Start

### 1. Install Dependencies
```bash
flutter pub get
```

### 2. Verify Code
```bash
flutter analyze
flutter test
```

### 3. Run Locally
```bash
flutter run
```

---

## 🗄️ Project Structure
```
lib/
├── core/
│   ├── config/       # Supabase URL & Anon Key
│   ├── theme/        # Dark aesthetic, Gold accents, Role colors & Typography
│   └── utils/        # Lakhs/Crores Formatter, Sound Announcer, CSV Exporter
├── models/           # UserProfile, Room, RoomTeam, Player, AuctionLot, Bid, SquadPick
├── services/         # SupabaseService (Auth, DB, Realtime) & AiAnalysisEngine
├── screens/          # Splash, Landing, Auth, Profile Setup, Dashboard, Create Room,
│                     # Join Room, Lobby, Auction Arena, Unsold Round, Squads, Analysis, Export
└── widgets/          # TimerRing, PlayerCard, BidButtons, TeamsDrawer, SoldOverlayDialog
```

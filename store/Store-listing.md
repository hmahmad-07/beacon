# PARC: store listing

Bundle id / package: `com.erp.app.admin.parc`

## Texts

**Name (30):** PARC

**Subtitle, App Store (30):** Your company at a glance

**Short description, Google Play (80):** Sales, people, stock, money and field work of PARC's businesses in one app.

**Keywords, App Store (100):** business,sales,dashboard,attendance,inventory,finance,reports,erp,staff,orders,canteen,water

**Description:**

PARC brings the company's businesses together on your phone: Corporate Canteen, Paani, Al Azeem Foundation and Rabia Trust Hospital.

Every module opens with its figures and graphs, and the details are one tap further.

- Sales: today, day by day and the last 12 months, by product, client and outlet
- HR: who is at work, attendance, people and salaries
- Inventory and purchasing: what is in stock, what was bought, from whom and at what price
- Finance: cash, banks, income and costs, clients and suppliers
- FieldFlo and Al Azeem: field visits, orders and daily checklists
- Costing: quotations, margins and coming events
- Customer chats: who is waiting for a reply on the company's business numbers
- Notifications as things happen, each with its details

PARC is for authorised staff only. You sign in with your employee code, and you see only the modules you are allowed to open.

## Which picture goes where

| Place | Folder or file | Size |
|---|---|---|
| App Store, iPhone 6.9" | `iOS/iPhone-6.9-inch` | 1320 x 2868 |
| App Store, iPad 13" | `iOS/iPad-13-inch` | 2064 x 2752 |
| App Store icon | already in the app; copy in `iOS/App-icon-1024.png` | 1024 x 1024 |
| Google Play, phone | `Android/Phone` | 1080 x 1920 |
| Google Play, 7" tablet | `Android/Tablet-7-inch` | 1200 x 1920 |
| Google Play, 10" tablet | `Android/Tablet-10-inch` | 1600 x 2560 |
| Google Play feature graphic | `Android/Feature-graphic-1024x500.png` | 1024 x 500 |
| Google Play icon | `Android/App-icon-512.png` | 512 x 512 |
| Website, social media | `Banner-1920x1080.png` | 1920 x 1080 |

All figures and names in the pictures are samples.

## Forms of the stores

- **Login for the reviewer:** both stores ask for one. Make a separate demo user on the dashboard for it, not the CEO's.
- **Privacy policy:** a public web address is needed in both.
- **Data the app handles:** name, employee code, email, phone, address and photo of the signed-in person; the address of the phone for notifications. Nothing is sold or used for advertising, there is no tracking, and everything travels encrypted.
- **Permissions:** notifications. iPhone also asks for the camera or photos, only when someone changes the picture of their profile. No location, microphone, contacts or calls.
- **Encryption question of Apple:** already answered in the app (standard HTTPS only).
- **Each new release:** raise the version in `pubspec.yaml`, e.g. `1.0.1+2`. The number after + must always go up.

# VenueBooks - Product Overview

## Executive Summary

**VenueBooks** is a standalone financial management application designed specifically for small business owners who manage multiple venues such as cafes, clubs, restaurants, or retail locations. The app enables owners to track daily sales and expenses, manage ownership structures, monitor profitability, and generate comprehensive financial reports—all without requiring an internet connection.

**Key Value Proposition:** Simple, secure, offline financial tracking with optional cloud backup for multi-device access.

---

## The Problem We're Solving

Small business owners managing multiple locations face several challenges:

1. **Complex Ownership Structures:** Multiple investors with different share percentages make profit calculations complicated
2. **Daily Financial Tracking:** Need to record sales and expenses consistently but existing tools are too complex or require internet
3. **Cash Flow Visibility:** Difficulty understanding which expenses are eating into profits
4. **Owner Withdrawals:** Tracking personal withdrawals and their impact on business profits
5. **Multi-Location Management:** Hard to see performance across different venues at a glance
6. **Data Privacy:** Reluctance to store sensitive financial data on third-party cloud servers

---

## Our Solution

VenueBooks provides a streamlined, offline-first desktop application (with mobile builds planned when feasible) that:

- **Works Anywhere:** Full functionality without internet connectivity
- **Laptop-Optimized:** Native Windows and macOS apps come first, with mobile builds planned when the shared codebase allows
- **Simplifies Daily Entry:** Quick forms to record sales and expenses in seconds
- **Calculates Automatically:** Instant profit calculations considering ownership shares
- **Visualizes Performance:** Clear charts and reports showing business health
- **Surfaces Missed Days:** In-app notification bar highlights any days without sales or expense entries
- **Protects Privacy:** Data stays on your device with optional Google Drive sync (JSON backups)
- **Adapts to You:** Customizable categories, expense types, and reporting periods

---

## Who Is This For?

### Primary Users
- Cafe owners managing multiple locations
- Club and restaurant operators
- Small retail business owners
- Franchise operators
- Business partners with shared ownership

### User Profile
- Manages 1-5 business locations
- Has multiple investors or partners
- Needs daily financial visibility
- Values data privacy
- Needs desktop/laptop access for detailed analysis today (mobile builds planned)
- May not always have reliable internet connectivity

---

## Core Features

### 1. Location & Ownership Management
**What it does:** Set up each business location with detailed ownership structures.

**Example:** "Café Downtown" with 60% owned by you, 25% by Investor A, and 15% by Investor B.

**Benefit:** Automatically calculates each owner's share of profits without manual math.

### 2. Daily Sales Tracking
**What it does:** Quick entry form to record daily sales by location.

**Features:**
- Amount entry with notes
- Location selection is mandatory (every sale must be tied to a venue)
- Optional sales categories (Food, Beverages, Events, etc.)
- Photo attachment for receipts
- Backdate entries if you miss a day

**Example:** "Saturday evening rush: 5,000 AED in Food & Beverages sales at Café Downtown"

**Benefit:** Takes less than 30 seconds to record each transaction.

### 3. Expense Management
**What it does:** Track all business expenses with detailed categorization.

**Features:**
- Predefined expense types (Salary, Rent, Utilities, Supplies, Marketing, etc.)
- Location selection is mandatory (every expense must be tied to a venue)
- Required description field
- Photo attachment for receipts
- View expenses by type, location, or time period

**Example:** "Paid weekly staff salaries: 1,200 AED for Café Downtown"

**Benefit:** Know exactly where your money is going and identify cost-cutting opportunities.

### 4. Profit Calculation & Reporting
**What it does:** Automatic profit calculation with multiple views.

**Calculations:**
- **Gross Profit:** Sales minus Expenses
- **Net Profit:** Gross Profit minus Owner Withdrawals
- **Per-Location Profit:** Individual venue performance
- **Per-Owner Profit:** Each owner's share based on ownership percentage

**Views:**
- Daily, weekly, monthly, quarterly, yearly, or custom date ranges
- Visual charts (line graphs, bar charts, pie charts)
- Numerical tables with all details
- Comparison reports (this month vs. last month)

**Benefit:** Understand your business health at a glance and make informed decisions.

### 5. Owner Withdrawal Tracking
**What it does:** Record when business owners take money out and see adjusted profits.

**Features:**
- Record withdrawal amount, date, and purpose
- View total withdrawals per owner
- Calculate profit after withdrawals
- Option to deduct based on ownership shares

**Example:** "Owner A withdrew 10,000 AED for personal expenses on Nov 20"

**Benefit:** Clear separation between business profits and personal withdrawals.

### 6. In-App Missed Day Notifications
**What it does:** Highlights any recent days where sales or expenses were not recorded.

**Features:**
- Automatic scan of recent days (default last 5, customizable range)
- Shows whether sales, expenses, or both were missed for each date
- Notification bar on Dashboard with quick links to fill in missing data
- Dismiss or snooze notifications, or silence them entirely

**Benefit:** Catch missed entries before they snowball into inaccurate books.

### 7. Data Management
**What it does:** Complete control over your financial data.

**Features:**
- **Local Storage:** All data stored on your device in SQLite
- **JSON Backups:** Automatic nightly backups saved as JSON with metadata (easy to review or convert to Excel)
- **Cloud Sync:** Optional Google Drive integration for multi-device access (opt-in, JSON format)
- **Data Export:** CSV, Excel, or PDF formats
- **Restore:** Easy recovery from any backup (JSON or SQLite)
- **10-Year History:** Keep a decade of financial records

**Benefit:** Your data stays local by default, with optional sync when you want it.

### 8. Security & Privacy
**What it does:** Protect your sensitive financial information.

**Features:**
- Local app usage requires no sign-in (fast startup)
- Google Sign-In only when enabling optional Drive sync
- Local-first data storage with no background uploads
- JSON backups stored locally; cloud sync is opt-in and transparent
- No telemetry, analytics, or data sharing

**Benefit:** Privacy-first design with security that matches your workflow.

---

## User Journey Example

### Day 1: Setup (10 minutes)
1. Download and install VenueBooks
2. Add your business locations (e.g., "Café Downtown," "Club Westside")
3. Set ownership percentages for each location
4. Add account owners (yourself and partners)
5. Customize expense types if needed
6. (Optional) Enable Google Drive sync if you want multi-device access

### Daily Routine (2-3 minutes/day)
1. Open the app on your laptop (notifications highlight missed days if any)
2. Quick Add Sale: "5,000 AED - Café Downtown - Saturday sales"
3. Quick Add Expense: "1,200 AED - Salary - Weekly staff payment"
4. Glance at updated profit calculation
5. Done!

### Weekly Review (5-10 minutes)
1. Open Dashboard
2. Review week's performance across all locations
3. Check expense breakdown
4. Compare to previous week
5. Identify trends or issues

### Monthly Analysis (15-20 minutes)
1. View monthly reports with charts
2. Export data to Excel for accountant
3. Calculate owner profit distributions
4. Record any owner withdrawals
5. Plan next month's budget based on insights

---

## Platform & Accessibility

### Available Platforms
- **Desktop (Primary):** Windows 10+, macOS 10.14+
- **Mobile (Secondary):** Android 7.0+ and iOS 13+ (built when the shared codebase allows)

### Offline-First Design
- Full functionality without internet
- Cloud sync only when you want it
- Queued operations sync when connection available

### Multi-Device Support
- Start on Windows or macOS, continue on another device once sync is enabled
- Optional sync via Google Drive JSON backups
- Consistent data across devices after manual or scheduled syncs

---

## Technical Highlights

> **For detailed technical information, see:** [VenueBooks Technical Specification](VenueBooks_Technical_Specification.md)

### Technology Stack
- **Framework:** Flutter 3.x (desktop-first, Windows/macOS)
- **Database:** SQLite (shared schema across desktop & potential mobile builds)
- **Backups/Sync:** JSON with metadata, optional Google Drive API integration
- **Security:** Local-first data, Google Sign-In only for Drive sync

### Performance Standards
- App launches in under 2 seconds
- Instant profit calculations
- Smooth 60 FPS interface
- Supports 10 years of transaction history
- Efficient even with thousands of records

### Data Storage
- All data stored locally first
- JSON backups with metadata for easy Excel conversion
- Optional Google Drive sync (opt-in, JSON format)
- Zero cost (uses free Google Drive storage)
- No subscription fees or usage limits

---

## Development Roadmap

### Phase 1: MVP (8-12 weeks)
**Focus:** Core desktop experience (Windows + macOS) for a single user

**Features:**
- Location and ownership management (locations required for sales/expenses)
- Sales and expense tracking with attachments
- Basic profit calculations and owner share summaries
- In-app missed day notifications (default 5-day lookback)
- Local SQLite database with JSON backups
- Optional Google Drive sync (manual or end-of-day)
- Simple dashboard with summary cards

**Deliverable:** Functional Windows and macOS desktop apps (Flutter native)

### Phase 2: Enhanced Features (4-6 weeks)
**Focus:** Advanced reporting, richer notifications, and mobile build exploration

**Features:**
- Visual charts and analytics
- Customizable categories and expense types
- Enhanced reporting with comparisons
- Data export (CSV, Excel, PDF)
- Dark mode theme
- Enhanced missed day notification features (history, custom rules)
- Evaluate Android/iOS builds if codebase meets criteria

**Deliverable:** Desktop apps with advanced analytics; mobile builds if feasible

### Phase 3: Cloud & Polish (3-4 weeks)
**Focus:** Multi-device sync and professional polish

**Features:**
- Google Drive cloud sync
- Automated backup scheduling
- Advanced filters and search
- Period-over-period comparisons
- Professional PDF reports
- Performance optimizations
- Onboarding tutorial

**Deliverable:** Production-ready, cross-platform application

### Post-Launch Features (Future)
- Multi-currency support
- Recurring expense templates
- Employee/staff access with permissions
- Budget forecasting
- Tax calculation helpers
- Accounting software integration
- AI-powered insights

**Total Timeline:** 4-6 months from start to full release

---

## Competitive Advantages

| Feature | VenueBooks | Generic Accounting Apps | Spreadsheets |
|---------|-----------|------------------------|--------------|
| **Offline-First** | ✅ Full functionality | ❌ Usually requires internet | ✅ Yes |
| **Multi-Location** | ✅ Built-in support | ⚠️ Complex setup | ⚠️ Manual tracking |
| **Ownership Shares** | ✅ Automatic calculations | ❌ Not available | ⚠️ Manual formulas |
| **Quick Entry** | ✅ Optimized forms (<30 sec) | ⚠️ Multiple clicks | ❌ Tedious |
| **Desktop + Optional Mobile** | ✅ Windows/macOS first (mobile builds planned) | ⚠️ Limited mobile | ⚠️ Not mobile-friendly |
| **Privacy** | ✅ Local-first, optional sync | ❌ Cloud-required | ✅ Local |
| **Cost** | ✅ One-time or free | ❌ Subscription | ✅ Free |
| **Learning Curve** | ✅ Intuitive | ❌ Steep | ⚠️ Requires knowledge |
| **Visual Reports** | ✅ Built-in charts | ✅ Available | ⚠️ Manual setup |
| **Missed Day Alerts** | ✅ In-app notification bar | ❌ Not available | ❌ Not available |

---

## Use Cases & Scenarios

### Scenario 1: Multi-Location Cafe Owner
**User:** Sarah owns three cafes across the city with two silent partners (20% each).

**Challenge:** She needs to track sales separately for each location, monitor shared expenses like marketing, and calculate each partner's monthly profit share.

**Solution with VenueBooks:**
- Sets up three locations with ownership structures
- Records daily sales per cafe in under a minute
- Assigns shared expenses to multiple locations or as general overhead
- Views dashboard showing profit per cafe and per owner automatically
- Generates monthly reports showing each partner's share for distribution

**Result:** 30 minutes saved daily, accurate profit distribution, better business insights.

### Scenario 2: Club Owner with Multiple Investors
**User:** Mike runs two nightclubs with four investors holding various shares.

**Challenge:** Complex ownership (Mike 40%, Investor A 25%, Investor B 20%, Investor C 10%, Investor D 5%), frequent owner withdrawals, and need to track what's spent vs. what's actually profit.

**Solution with VenueBooks:**
- Sets up both clubs with detailed ownership percentages
- Records nightly sales and next-day expenses
- Tracks owner withdrawals with purposes (personal, business investment, etc.)
- Views "Profit After Withdrawals" to see actual available cash
- Generates quarterly reports showing each investor's return

**Result:** Transparent financial management, reduced partner disputes, clear cash flow visibility.

### Scenario 3: Restaurant Owner Between Locations
**User:** Carlos manages a restaurant and splits time between venues and his home office.

**Challenge:** Needs to keep books up to date while moving between different laptops/devices.

**Solution with VenueBooks:**
- Records daily sales/expenses on his Windows laptop at the restaurant
- Enables Google Drive sync so his macOS laptop at home stays in sync (end-of-day uploads)
- Uses the in-app notification bar to catch any missed days before closing books
- Exports monthly reports from whichever device he's using that day

**Result:** Consistent financial tracking across devices, no missed entries, and no always-on internet requirement.

---

## Security & Compliance

### Data Protection
- **Local-First Storage:** Data lives on your device by default (no background uploads)
- **Optional Sync:** When enabled, Google Drive transfers occur over HTTPS/TLS
- **Authentication:** Google Sign-In is only required for Drive sync; local usage has no login
- **Access Control:** Sync tokens stored securely using OS-provided credential stores

### Privacy Guarantees
- **No Telemetry:** App doesn't track usage or send analytics
- **No Third-Party Sharing:** Your data is never shared or sold
- **Local-First:** Data stays on your device by default
- **User Control:** You decide if/when to enable cloud sync
- **GDPR Compliant:** Complete data ownership and deletion rights

### Backup & Recovery
- **Automated Backups:** Nightly local backups (last 10 retained)
- **Cloud Backup:** Optional JSON backup to Google Drive (opt-in)
- **Easy Restore:** One-click restoration from any backup
- **Export Anytime:** Full data export in multiple formats

---

## Pricing Model (To Be Determined)

### Option 1: One-Time Purchase
- Single payment for lifetime access
- All future updates included
- No subscriptions or hidden fees
- **Estimated:** $29.99 - $49.99

### Option 2: Freemium Model
- **Free Tier:** Single location, basic features
- **Premium Tier:** Unlimited locations, advanced reports, cloud sync
- **Estimated:** $4.99/month or $39.99/year

### Option 3: Free & Open Source
- Completely free application
- Open source code
- Community-driven development
- Optional donations

**Recommendation:** Start with Option 1 (one-time purchase) to attract users who want privacy and no ongoing costs.

---

## Success Metrics

### User Satisfaction
- Daily active usage rate > 70%
- Average recording time < 2 minutes/day
- User retention after 3 months > 80%
- User satisfaction rating > 4.5/5 (survey or review sites)

### Technical Performance
- Crash-free rate > 99.5%
- App startup < 2 seconds
- Cloud sync success > 98%
- Zero data loss incidents

### Business Impact (User Outcomes)
- Time saved vs. spreadsheets: 20+ hours/month
- Financial accuracy improvement
- Better cash flow visibility
- Reduced partner disputes through transparency

---

## Risk Mitigation

### Technical Risks
| Risk | Impact | Likelihood | Mitigation |
|------|--------|-----------|------------|
| Data loss | High | Low | Multiple backup layers, automated backups |
| Sync conflicts | Medium | Medium | JSON metadata + user-directed conflict resolution |
| Performance degradation | Medium | Low | Regular performance testing, database optimization |
| Security breach | High | Low | Local-first design, optional sync, periodic security reviews |

### Business Risks
| Risk | Impact | Likelihood | Mitigation |
|------|--------|-----------|------------|
| Low user adoption | High | Medium | Simple UX, clear value proposition, free trial |
| Competition | Medium | High | Focus on niche (venues), offline-first advantage |
| Platform changes | Medium | Low | Cross-platform framework, avoid platform-specific APIs |
| Support burden | Medium | Medium | Comprehensive documentation, in-app help |

---

## Frequently Asked Questions

### General Questions

**Q: Do I need internet to use VenueBooks?**
A: No! VenueBooks works completely offline. Internet is only needed if you want to enable optional cloud sync to Google Drive.

**Q: How many locations can I manage?**
A: Unlimited locations. Set up as many venues as you need.

**Q: Can multiple people use the app?**
A: Currently designed for single-user access. Multi-user features are planned for future releases.

**Q: Is my data secure?**
A: Yes. Your data stays on your device by default with no background uploads. If you enable Google Drive sync, transfers happen over secure HTTPS and you remain in control of what is uploaded.

**Q: What happens if I lose my device?**
A: If you enabled cloud sync or copied your JSON backups, simply install the app on another machine, sign in to Google Drive (if used), and restore from the latest backup file.

### Technical Questions

**Q: What devices are supported?**
A: Primary support is for Windows 10+ and macOS 10.14+. Android/iOS builds are planned once the shared codebase allows. Linux support may follow community demand.

**Q: How much storage does the app need?**
A: About 50MB for the app, plus storage for your data. Even 10 years of daily entries typically uses less than 100MB (excluding photo attachments).

**Q: Can I export my data?**
A: Yes! Export to CSV, Excel, or PDF formats anytime.

**Q: How far back can I see my history?**
A: The app retains 10 years of transaction history by default.

### Financial Questions

**Q: Does it calculate taxes?**
A: Not in the MVP. Tax calculation features are planned for future updates.

**Q: Can it handle multiple currencies?**
A: MVP supports Dubai Dirham (AED). Multi-currency support is planned for future releases.

**Q: Can I connect it to my bank account?**
A: Not currently. All entries are manual. Bank integration may be considered for future versions.

---

## Getting Started

### For End Users (When Available)
1. Download VenueBooks for Windows or macOS from the project website
2. Add your first business location
3. Set up ownership structure if you have partners
4. (Optional) Enable Google Drive sync if you need multi-device access
5. Start recording your daily sales and expenses
6. Review your first weekly report

### For Developers
1. Review the [Technical Specification Document](VenueBooks_Technical_Specification.md)
2. Set up development environment (Flutter SDK)
3. Clone repository and review code structure
4. Follow development phases (MVP → Enhanced → Cloud)
5. Conduct thorough testing at each phase
6. Package Windows/macOS builds for direct download distribution

---

## Support & Contact

### Documentation
- **Product Overview:** This document
- **Technical Specification:** [VenueBooks_Technical_Specification.md](VenueBooks_Technical_Specification.md)
- **User Guide:** (To be created)
- **Developer Documentation:** (To be created)

---

## Conclusion

VenueBooks addresses a clear need in the small business market: simple, secure, offline financial tracking for venue owners with complex ownership structures. By focusing on ease of use, privacy, and practical daily workflows, VenueBooks empowers business owners to maintain accurate financial records and make informed decisions without the complexity of traditional accounting software.

**Next Steps:**
1. Review and approve this product overview
2. Study the technical specification for implementation details
3. Begin Phase 1 (MVP) development
4. Conduct user testing with target audience
5. Iterate based on feedback
6. Launch publicly

---

**Document Version:** 1.0  
**Last Updated:** November 23, 2025  
**Status:** Ready for Development

---

*For technical implementation details, refer to the [VenueBooks Technical Specification](tech_specs.md).*
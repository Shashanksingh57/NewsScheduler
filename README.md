# NewsScheduler

A personalized news recommendation iOS app that aggregates articles from 100+ RSS feeds and provides ML-powered recommendations, integrated with Apple News+.

## Features

### Phase 1: Apple News+ Smart Notifications
- Schedule daily notifications for your favorite news topics
- Direct deep linking to Apple News+ content
- Custom topic creation
- Smart notification scheduling with Do Not Disturb support

### Phase 2: Intelligent Article Recommendations
- **Backend (Python/Flask)**: Aggregates 1,600+ articles daily from 105 RSS feeds
- **ML Recommendations**: Personalized article scoring based on reading history
- **For You Feed**: ML-ranked personalized recommendations
- **Browse View**: Search and filter 1,800+ articles by topic and source
- **Reading History**: Track liked articles to improve recommendations
- **Apple News+ Integration**: Copy-title-and-open flow for reading full articles

## Quick Start

### Backend Setup
```bash
cd applenews_backend
./setup.sh
source venv/bin/activate
PORT=5001 python server.py
```

### iOS App
1. Open `NewsScheduler.xcodeproj` in Xcode
2. Run (⌘R)
3. In Settings, configure backend URL: `http://localhost:5001`
4. Test connection and start browsing!

## Cost Savings
- NewsAPI Business: $5,388/year
- Our Solution: $0/year
- Articles: 1,600+ daily from 105 RSS feeds

## Author
Shashank Singh

---
**Status**: ✅ Complete | **Last Updated**: November 2025

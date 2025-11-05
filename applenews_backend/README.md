# Apple News Recommendation Backend

RSS-based article aggregator and recommendation system for Apple News+.

## Overview

This backend server:
- Fetches articles from 100+ RSS feeds every 15 minutes
- Processes articles with NLP (keyword extraction, topic classification)
- Learns from user reading history
- Provides personalized article recommendations via REST API
- Serves iOS app with real-time article feeds

## Architecture

```
┌─────────────────────────────────────────┐
│           Backend Components            │
├─────────────────────────────────────────┤
│  RSS Aggregator    → Fetch feeds        │
│  Article Processor → NLP, deduplication │
│  Recommender       → ML scoring         │
│  Database (SQLite) → Storage            │
│  Flask API         → REST endpoints     │
│  APScheduler       → Background tasks   │
└─────────────────────────────────────────┘
```

## Prerequisites

- **Python 3.8+**
- **Mac Mini** (or any always-on machine)
- **5GB free disk space** (for article database)

## Installation

### 1. Clone Repository

```bash
cd "/path/to/applenews_recommender_phase2"
cd applenews_backend
```

### 2. Create Virtual Environment

```bash
python3 -m venv venv
source venv/bin/activate  # On Windows: venv\Scripts\activate
```

### 3. Install Dependencies

```bash
pip install -r requirements.txt
```

### 4. (Optional) Download NLTK Data

If using NLTK for advanced NLP:

```python
python -c "import nltk; nltk.download('punkt'); nltk.download('stopwords')"
```

## Configuration

### Environment Variables

Create a `.env` file (optional):

```bash
# Server Configuration
HOST=0.0.0.0
PORT=5000
DEBUG=False

# Database
DATABASE_PATH=news_articles.db

# Logging
LOG_LEVEL=INFO
```

### RSS Feed Configuration

Edit `config.py` to add/remove RSS feeds:

```python
RSS_FEEDS = {
    'technology': [
        'https://techcrunch.com/feed/',
        'https://www.theverge.com/rss/index.xml',
        # Add more feeds...
    ],
    # Add more categories...
}
```

## Running the Server

### Development Mode

```bash
python server.py
```

Server will start on `http://localhost:5000`

### Production Mode (Mac Mini)

Using **systemd** (Linux) or **launchd** (macOS):

#### macOS (launchd)

Create `~/Library/LaunchAgents/com.applenews.backend.plist`:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>com.applenews.backend</string>

    <key>ProgramArguments</key>
    <array>
        <string>/path/to/venv/bin/python</string>
        <string>/path/to/applenews_backend/server.py</string>
    </array>

    <key>WorkingDirectory</key>
    <string>/path/to/applenews_backend</string>

    <key>RunAtLoad</key>
    <true/>

    <key>KeepAlive</key>
    <true/>

    <key>StandardOutPath</key>
    <string>/path/to/logs/backend.log</string>

    <key>StandardErrorPath</key>
    <string>/path/to/logs/backend.error.log</string>
</dict>
</plist>
```

Load the service:

```bash
launchctl load ~/Library/LaunchAgents/com.applenews.backend.plist
```

Check status:

```bash
launchctl list | grep applenews
```

## API Endpoints

### Health Check

```bash
GET /api/health
```

**Response:**
```json
{
  "status": "healthy",
  "timestamp": "2025-01-05T10:30:00",
  "database": {
    "total_articles": 5234,
    "total_reads": 142,
    "unique_sources": 87
  },
  "scheduler_running": true
}
```

### Get Recommended Articles

```bash
GET /api/articles/recommended?limit=100
```

**Response:**
```json
{
  "success": true,
  "count": 100,
  "articles": [
    {
      "id": "abc123",
      "title": "Article Title",
      "summary": "Article summary...",
      "url": "https://...",
      "source": "TechCrunch",
      "published_at": "2025-01-05T09:00:00",
      "topics": ["technology", "business"],
      "keywords": ["ai", "startup", "funding"],
      "score": 0.856
    }
  ]
}
```

### Browse All Articles

```bash
GET /api/articles/browse?topic=technology&limit=50
```

Query parameters:
- `topic`: Filter by topic (optional)
- `source`: Filter by source (optional)
- `search`: Search query (optional)
- `limit`: Number of articles (default: 50)

### Add Reading History

```bash
POST /api/reading-history
Content-Type: application/json

{
  "article_id": "abc123",
  "article_title": "Article Title",
  "article_url": "https://...",
  "source": "TechCrunch",
  "timestamp": "2025-01-05T10:30:00",
  "liked": true,
  "opened_from_app": true
}
```

### Get Statistics

```bash
GET /api/stats
```

**Response:**
```json
{
  "success": true,
  "database": {
    "total_articles": 5234,
    "total_reads": 142
  },
  "user_preferences": {
    "favorite_sources": {
      "TechCrunch": 0.85,
      "The Verge": 0.72
    },
    "liked_count": 28,
    "total_reads": 142
  }
}
```

### Manual Article Fetch

```bash
POST /api/fetch-now
```

Triggers immediate RSS feed fetch (for testing).

### Get RSS Sources

```bash
GET /api/sources
```

Returns list of all configured RSS feeds.

## Testing

### Test Individual Components

```bash
# Test database
python database.py

# Test RSS aggregator
python rss_aggregator.py

# Test article processor
python article_processor.py

# Test recommender
python recommender.py
```

### Test API Endpoints

```bash
# Health check
curl http://localhost:5000/api/health

# Get recommendations
curl http://localhost:5000/api/articles/recommended?limit=10

# Browse technology articles
curl http://localhost:5000/api/articles/browse?topic=technology

# Add reading history
curl -X POST http://localhost:5000/api/reading-history \
  -H "Content-Type: application/json" \
  -d '{"article_title":"Test Article","source":"TechCrunch","liked":true}'

# Get stats
curl http://localhost:5000/api/stats

# Trigger manual fetch
curl -X POST http://localhost:5000/api/fetch-now
```

## Database Schema

### Articles Table

```sql
CREATE TABLE articles (
    id TEXT PRIMARY KEY,
    title TEXT NOT NULL,
    summary TEXT,
    url TEXT NOT NULL,
    source TEXT NOT NULL,
    author TEXT,
    published_at TIMESTAMP NOT NULL,
    fetched_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    image_url TEXT,
    topics TEXT,  -- JSON array
    keywords TEXT,  -- JSON array
    UNIQUE(url, source)
);
```

### Reading History Table

```sql
CREATE TABLE reading_history (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    article_id TEXT,
    article_title TEXT NOT NULL,
    article_url TEXT,
    source TEXT,
    timestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    liked BOOLEAN DEFAULT 0,
    opened_from_app BOOLEAN DEFAULT 1,
    FOREIGN KEY (article_id) REFERENCES articles(id)
);
```

## Performance

### Expected Metrics

- **Article fetch**: ~500-1000 articles per 15-minute cycle
- **Database size**: ~100MB for 10,000 articles
- **API response time**: <500ms for recommendations
- **Memory usage**: ~200-300MB
- **CPU usage**: <5% (idle), ~20% (during fetch)

### Optimization Tips

1. **Database**: Add indexes for frequently queried fields
2. **Fetching**: Increase `FETCH_INTERVAL_MINUTES` if too many articles
3. **Deduplication**: Tune similarity thresholds in `article_processor.py`
4. **Caching**: Add Redis for faster API responses (future enhancement)

## Troubleshooting

### Issue: No articles fetched

**Check:**
```bash
# Check logs
tail -f backend.log

# Test single RSS feed
python -c "
import feedparser
feed = feedparser.parse('https://techcrunch.com/feed/')
print(f'Entries: {len(feed.entries)}')
"
```

### Issue: High memory usage

**Solution:**
- Reduce `ARTICLE_RETENTION_DAYS` in config.py
- Run `db.cleanup_old_articles()` manually

### Issue: Slow recommendations

**Solution:**
- Reduce `DEFAULT_RECOMMENDATION_LIMIT`
- Add database indexes
- Profile with `python -m cProfile server.py`

### Issue: RSS feed failing

**Check:**
- Feed URL is accessible: `curl <feed-url>`
- Feed format is valid: Use https://validator.w3.org/feed/
- Add to `config.py` blacklist if consistently failing

## Monitoring

### Log Files

Default location: `backend.log` and `backend.error.log`

Watch logs:
```bash
tail -f backend.log
```

### Health Monitoring

Add cron job to ping health endpoint:

```bash
# Check every 5 minutes
*/5 * * * * curl -s http://localhost:5000/api/health > /dev/null || echo "Backend down!" | mail -s "Alert" you@email.com
```

## Maintenance

### Daily Tasks

- Monitor logs for errors
- Check API health endpoint

### Weekly Tasks

- Review article fetch statistics
- Cleanup old articles: `curl -X POST http://localhost:5000/api/cleanup`
- Check disk space

### Monthly Tasks

- Update RSS feed list (add/remove sources)
- Review and optimize database
- Update Python dependencies: `pip install --upgrade -r requirements.txt`

## Security

### Best Practices

1. **Firewall**: Only expose port 5000 to local network
2. **No Authentication**: API assumes trusted local network
3. **HTTPS**: For production, add nginx reverse proxy with SSL
4. **Rate Limiting**: Add Flask-Limiter if exposing publicly

### Production Setup (with nginx)

```nginx
server {
    listen 80;
    server_name newsbackend.local;

    location / {
        proxy_pass http://localhost:5000;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
    }
}
```

## Future Enhancements

### Phase 2B-2D

- [ ] Advanced ML with scikit-learn (TF-IDF, LDA)
- [ ] Collaborative filtering (multi-user)
- [ ] Article content extraction (full text)
- [ ] Image caching for offline use
- [ ] Push notifications for highly-scored articles
- [ ] Web scraping for sources without RSS
- [ ] Redis caching for API responses

## License

MIT License - See LICENSE file

## Support

For issues or questions:
- Check logs first
- Review this README
- Open issue on GitHub

---

**Backend Version**: 1.0.0 (Phase 2A)
**Last Updated**: January 2025

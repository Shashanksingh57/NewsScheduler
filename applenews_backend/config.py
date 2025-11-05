"""
Configuration file for Apple News Backend
Contains RSS feed lists, settings, and constants
"""

import os

# Server Configuration
HOST = os.getenv('HOST', '0.0.0.0')
PORT = int(os.getenv('PORT', 5000))
DEBUG = os.getenv('DEBUG', 'False').lower() == 'true'

# Database Configuration
DATABASE_PATH = os.getenv('DATABASE_PATH', 'news_articles.db')

# Article Fetch Settings
FETCH_INTERVAL_MINUTES = 15  # Fetch RSS feeds every 15 minutes
MAX_ARTICLES_PER_FEED = 50   # Limit articles per feed to prevent spam
ARTICLE_RETENTION_DAYS = 7    # Keep articles for 7 days

# Recommendation Settings
DEFAULT_RECOMMENDATION_LIMIT = 100
DEFAULT_BROWSE_LIMIT = 50

# RSS Feed Sources
# Curated list of RSS feeds from major publishers available in Apple News+
RSS_FEEDS = {
    'technology': [
        # TechCrunch
        'https://techcrunch.com/feed/',
        'https://techcrunch.com/category/artificial-intelligence/feed/',
        'https://techcrunch.com/category/startups/feed/',
        'https://techcrunch.com/category/apps/feed/',

        # The Verge
        'https://www.theverge.com/rss/index.xml',
        'https://www.theverge.com/tech/rss/index.xml',
        'https://www.theverge.com/science/rss/index.xml',

        # Wired
        'https://www.wired.com/feed/rss',
        'https://www.wired.com/feed/category/gear/latest/rss',
        'https://www.wired.com/feed/category/science/latest/rss',
        'https://www.wired.com/feed/category/business/latest/rss',

        # Ars Technica
        'https://feeds.arstechnica.com/arstechnica/index',
        'https://feeds.arstechnica.com/arstechnica/technology-lab',
        'https://feeds.arstechnica.com/arstechnica/gadgets',

        # Engadget
        'https://www.engadget.com/rss.xml',

        # CNET
        'https://www.cnet.com/rss/news/',
        'https://www.cnet.com/rss/mobile/',

        # MIT Technology Review
        'https://www.technologyreview.com/feed/',
    ],

    'business': [
        # Wall Street Journal
        'https://feeds.content.dowjones.io/public/rss/RSSMarketsMain',
        'https://feeds.content.dowjones.io/public/rss/WSJcomUSBusiness',
        'https://feeds.content.dowjones.io/public/rss/RSSWorldNews',
        'https://feeds.content.dowjones.io/public/rss/RSSUSnews',
        'https://feeds.content.dowjones.io/public/rss/RSSWSJD',

        # Reuters
        'https://feeds.reuters.com/reuters/businessNews',
        'https://feeds.reuters.com/reuters/companyNews',
        'https://feeds.reuters.com/reuters/economy',

        # Financial Times
        'https://www.ft.com/?format=rss',

        # Business Insider
        'https://www.businessinsider.com/rss',

        # Fortune
        'https://fortune.com/feed',

        # Fast Company
        'https://www.fastcompany.com/latest/rss',
    ],

    'general': [
        # New York Times
        'https://rss.nytimes.com/services/xml/rss/nyt/HomePage.xml',
        'https://rss.nytimes.com/services/xml/rss/nyt/World.xml',
        'https://rss.nytimes.com/services/xml/rss/nyt/US.xml',
        'https://rss.nytimes.com/services/xml/rss/nyt/Technology.xml',
        'https://rss.nytimes.com/services/xml/rss/nyt/Business.xml',
        'https://rss.nytimes.com/services/xml/rss/nyt/Science.xml',

        # Washington Post
        'https://feeds.washingtonpost.com/rss/national',
        'https://feeds.washingtonpost.com/rss/politics',
        'https://feeds.washingtonpost.com/rss/technology',
        'https://feeds.washingtonpost.com/rss/business',

        # BBC
        'https://feeds.bbci.co.uk/news/rss.xml',
        'https://feeds.bbci.co.uk/news/world/rss.xml',
        'https://feeds.bbci.co.uk/news/technology/rss.xml',
        'https://feeds.bbci.co.uk/news/science_and_environment/rss.xml',

        # Associated Press
        'https://rsshub.app/apnews/topics/apf-topnews',
        'https://rsshub.app/apnews/topics/apf-usnews',
        'https://rsshub.app/apnews/topics/apf-worldnews',

        # LA Times
        'https://www.latimes.com/rss2.0.xml',

        # The Guardian
        'https://www.theguardian.com/world/rss',
        'https://www.theguardian.com/uk/technology/rss',
        'https://www.theguardian.com/uk/business/rss',
    ],

    'science': [
        # Scientific American
        'https://rss.sciam.com/ScientificAmerican-Global',

        # National Geographic
        'https://www.nationalgeographic.com/feeds/news/',

        # Science Daily
        'https://www.sciencedaily.com/rss/all.xml',

        # Smithsonian Magazine
        'https://www.smithsonianmag.com/rss/latest_articles/',

        # The Verge Science
        'https://www.theverge.com/science/rss/index.xml',

        # Ars Technica Science
        'https://feeds.arstechnica.com/arstechnica/science',
    ],

    'health': [
        # Health.com
        'https://www.health.com/syndication/feed',

        # WebMD
        'https://rssfeeds.webmd.com/rss/rss.aspx?RSSSource=RSS_PUBLIC',

        # NYT Health
        'https://rss.nytimes.com/services/xml/rss/nyt/Health.xml',

        # BBC Health
        'https://feeds.bbci.co.uk/news/health/rss.xml',
    ],

    'sports': [
        # ESPN
        'https://www.espn.com/espn/rss/news',

        # Sports Illustrated
        'https://www.si.com/.rss/full/',

        # The Athletic (if RSS available)
        # Note: The Athletic may require alternative approach
    ],

    'entertainment': [
        # Variety
        'https://variety.com/feed/',

        # The Hollywood Reporter
        'https://www.hollywoodreporter.com/feed/',

        # Entertainment Weekly
        'https://ew.com/feed/',

        # Rolling Stone
        'https://www.rollingstone.com/feed/',

        # Billboard
        'https://www.billboard.com/feed/',
    ],

    'politics': [
        # Politico
        'https://www.politico.com/rss/politics08.xml',

        # The Hill
        'https://thehill.com/feed',

        # NPR Politics
        'https://feeds.npr.org/1014/rss.xml',

        # Washington Post Politics
        'https://feeds.washingtonpost.com/rss/politics',

        # NYT Politics
        'https://rss.nytimes.com/services/xml/rss/nyt/Politics.xml',
    ],

    'lifestyle': [
        # Vogue
        'https://www.vogue.com/feed/rss',

        # GQ
        'https://www.gq.com/feed/rss',

        # Bon Appétit
        'https://www.bonappetit.com/feed/rss',

        # Travel + Leisure
        'https://www.travelandleisure.com/syndication/rss',

        # Architectural Digest
        'https://www.architecturaldigest.com/feed/rss',
    ],
}

# Flatten all feeds into a single list
ALL_RSS_FEEDS = []
for category, feeds in RSS_FEEDS.items():
    for feed_url in feeds:
        ALL_RSS_FEEDS.append({
            'url': feed_url,
            'category': category
        })

# Topic Keywords for Classification
# Used to categorize articles when RSS category isn't clear
TOPIC_KEYWORDS = {
    'technology': [
        'tech', 'software', 'hardware', 'ai', 'artificial intelligence',
        'machine learning', 'startup', 'app', 'gadget', 'device',
        'computer', 'internet', 'digital', 'cyber', 'robot', 'automation'
    ],
    'business': [
        'business', 'economy', 'finance', 'market', 'stock', 'investment',
        'trade', 'company', 'corporate', 'ceo', 'entrepreneur', 'earnings',
        'profit', 'revenue', 'acquisition', 'merger'
    ],
    'science': [
        'science', 'research', 'study', 'discovery', 'experiment', 'biology',
        'chemistry', 'physics', 'space', 'astronomy', 'climate', 'environment',
        'nature', 'evolution', 'genome', 'medicine'
    ],
    'health': [
        'health', 'medical', 'doctor', 'hospital', 'disease', 'treatment',
        'vaccine', 'drug', 'fitness', 'nutrition', 'wellness', 'mental health',
        'covid', 'pandemic', 'virus'
    ],
    'politics': [
        'politics', 'government', 'election', 'vote', 'congress', 'senate',
        'president', 'legislation', 'policy', 'democrat', 'republican',
        'campaign', 'white house', 'supreme court'
    ],
    'sports': [
        'sports', 'football', 'basketball', 'baseball', 'soccer', 'nfl',
        'nba', 'mlb', 'athlete', 'game', 'championship', 'olympics',
        'tennis', 'golf'
    ],
    'entertainment': [
        'entertainment', 'movie', 'film', 'music', 'album', 'concert', 'actor',
        'actress', 'celebrity', 'hollywood', 'streaming', 'tv', 'show', 'series',
        'netflix', 'disney'
    ],
}

# Logging Configuration
LOG_LEVEL = os.getenv('LOG_LEVEL', 'INFO')
LOG_FORMAT = '%(asctime)s - %(name)s - %(levelname)s - %(message)s'

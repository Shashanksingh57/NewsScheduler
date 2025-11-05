"""
Flask REST API Server
Main backend server for Apple News Recommendation System
"""

from flask import Flask, jsonify, request
from flask_cors import CORS
from apscheduler.schedulers.background import BackgroundScheduler
import logging
from datetime import datetime
import atexit

# Import our modules
import config
from database import Database
from rss_aggregator import RSSAggregator
from article_processor import ArticleProcessor
from recommender import SimpleRecommender

# Setup logging
logging.basicConfig(level=getattr(logging, config.LOG_LEVEL), format=config.LOG_FORMAT)
logger = logging.getLogger(__name__)

# Initialize Flask app
app = Flask(__name__)
CORS(app)  # Enable CORS for iOS app

# Initialize components
db = Database(config.DATABASE_PATH)
aggregator = RSSAggregator()
processor = ArticleProcessor()
recommender = SimpleRecommender(db)

# Background scheduler for periodic RSS fetching
scheduler = BackgroundScheduler()


# ============================================================================
# Background Tasks
# ============================================================================

def fetch_and_process_articles():
    """
    Background task to fetch RSS feeds and process articles
    Runs every FETCH_INTERVAL_MINUTES
    """
    try:
        logger.info("Starting scheduled article fetch...")

        # Fetch from all RSS feeds
        result = aggregator.fetch_all_feeds()
        articles = result['articles']
        fetch_stats = result['stats']

        logger.info(f"Fetched {len(articles)} articles from {fetch_stats['feeds_processed']} feeds")

        # Process articles (keywords, topics, deduplication)
        processed_articles = processor.process_articles_batch(articles)

        # Insert into database
        insert_stats = db.insert_articles_batch(processed_articles)

        logger.info(f"Inserted {insert_stats['inserted']} new articles, {insert_stats['duplicates']} duplicates")

        # Cleanup old articles
        deleted = db.cleanup_old_articles()
        if deleted > 0:
            logger.info(f"Cleaned up {deleted} old articles")

        return {
            'success': True,
            'fetched': len(articles),
            'processed': len(processed_articles),
            'inserted': insert_stats['inserted'],
            'duplicates': insert_stats['duplicates']
        }

    except Exception as e:
        logger.error(f"Error in scheduled fetch: {e}", exc_info=True)
        return {'success': False, 'error': str(e)}


# ============================================================================
# API Endpoints
# ============================================================================

@app.route('/api/health', methods=['GET'])
def health_check():
    """Health check endpoint"""
    try:
        stats = db.get_stats()
        return jsonify({
            'status': 'healthy',
            'timestamp': datetime.now().isoformat(),
            'database': stats,
            'scheduler_running': scheduler.running
        })
    except Exception as e:
        return jsonify({
            'status': 'unhealthy',
            'error': str(e)
        }), 500


@app.route('/api/articles/recommended', methods=['GET'])
def get_recommended_articles():
    """
    Get personalized article recommendations
    Query params:
      - limit: number of articles to return (default: 100)
    """
    try:
        limit = request.args.get('limit', config.DEFAULT_RECOMMENDATION_LIMIT, type=int)

        # Get recent articles from database
        recent_articles = db.get_recent_articles(limit=500)  # Get more for better filtering

        # Get recommendations from ML model
        recommendations = recommender.get_recommendations(recent_articles, limit=limit)

        return jsonify({
            'success': True,
            'count': len(recommendations),
            'articles': recommendations
        })

    except Exception as e:
        logger.error(f"Error getting recommendations: {e}", exc_info=True)
        return jsonify({
            'success': False,
            'error': str(e)
        }), 500


@app.route('/api/articles/browse', methods=['GET'])
def browse_articles():
    """
    Browse all recent articles with optional filtering
    Query params:
      - topic: filter by topic (optional)
      - source: filter by source (optional)
      - limit: number of articles (default: 50)
      - search: search query (optional)
    """
    try:
        topic = request.args.get('topic')
        source = request.args.get('source')
        search_query = request.args.get('search')
        limit = request.args.get('limit', config.DEFAULT_BROWSE_LIMIT, type=int)

        if search_query:
            # Search by query
            articles = db.search_articles(search_query, limit=limit)
        elif source:
            # Filter by source
            articles = db.get_articles_by_source(source, limit=limit)
        elif topic:
            # Filter by topic
            articles = db.get_recent_articles(limit=limit, topic=topic)
        else:
            # Get all recent articles
            articles = db.get_recent_articles(limit=limit)

        # Rank by freshness
        articles = processor.rank_by_freshness(articles)

        return jsonify({
            'success': True,
            'count': len(articles),
            'filters': {
                'topic': topic,
                'source': source,
                'search': search_query
            },
            'articles': articles
        })

    except Exception as e:
        logger.error(f"Error browsing articles: {e}", exc_info=True)
        return jsonify({
            'success': False,
            'error': str(e)
        }), 500


@app.route('/api/articles/<article_id>', methods=['GET'])
def get_article(article_id):
    """Get a specific article by ID"""
    try:
        # Query database for article
        articles = db.search_articles(article_id, limit=1)

        if not articles:
            return jsonify({
                'success': False,
                'error': 'Article not found'
            }), 404

        return jsonify({
            'success': True,
            'article': articles[0]
        })

    except Exception as e:
        logger.error(f"Error getting article: {e}", exc_info=True)
        return jsonify({
            'success': False,
            'error': str(e)
        }), 500


@app.route('/api/reading-history', methods=['POST'])
def add_reading_history():
    """
    Add a reading history entry from iOS app
    Body: {article_id, article_title, article_url, source, timestamp, liked, opened_from_app}
    """
    try:
        data = request.get_json()

        if not data or 'article_title' not in data:
            return jsonify({
                'success': False,
                'error': 'Missing required field: article_title'
            }), 400

        # Add to database
        history_id = db.add_reading_history(data)

        logger.info(f"Added reading history: {data.get('article_title')}")

        return jsonify({
            'success': True,
            'id': history_id
        })

    except Exception as e:
        logger.error(f"Error adding reading history: {e}", exc_info=True)
        return jsonify({
            'success': False,
            'error': str(e)
        }), 500


@app.route('/api/reading-history', methods=['GET'])
def get_reading_history():
    """
    Get reading history
    Query params:
      - limit: number of entries (default: 100)
      - liked_only: boolean (default: false)
    """
    try:
        limit = request.args.get('limit', 100, type=int)
        liked_only = request.args.get('liked_only', 'false').lower() == 'true'

        history = db.get_reading_history(limit=limit, liked_only=liked_only)

        return jsonify({
            'success': True,
            'count': len(history),
            'history': history
        })

    except Exception as e:
        logger.error(f"Error getting reading history: {e}", exc_info=True)
        return jsonify({
            'success': False,
            'error': str(e)
        }), 500


@app.route('/api/stats', methods=['GET'])
def get_stats():
    """
    Get user statistics and preferences
    """
    try:
        # Database stats
        db_stats = db.get_stats()

        # User preferences from reading history
        user_prefs = db.get_user_preferences()

        return jsonify({
            'success': True,
            'database': db_stats,
            'user_preferences': user_prefs
        })

    except Exception as e:
        logger.error(f"Error getting stats: {e}", exc_info=True)
        return jsonify({
            'success': False,
            'error': str(e)
        }), 500


@app.route('/api/fetch-now', methods=['POST'])
def trigger_fetch():
    """
    Manually trigger article fetch (for testing/debugging)
    """
    try:
        result = fetch_and_process_articles()

        return jsonify({
            'success': result.get('success', False),
            'message': 'Article fetch completed',
            'stats': result
        })

    except Exception as e:
        logger.error(f"Error triggering fetch: {e}", exc_info=True)
        return jsonify({
            'success': False,
            'error': str(e)
        }), 500


@app.route('/api/sources', methods=['GET'])
def get_sources():
    """Get list of all RSS feed sources"""
    sources = []
    for category, feeds in config.RSS_FEEDS.items():
        sources.append({
            'category': category,
            'feed_count': len(feeds),
            'feeds': feeds
        })

    return jsonify({
        'success': True,
        'total_feeds': len(config.ALL_RSS_FEEDS),
        'by_category': sources
    })


# ============================================================================
# Scheduler Setup
# ============================================================================

def start_scheduler():
    """Start the background scheduler"""
    if not scheduler.running:
        # Schedule periodic RSS fetching
        scheduler.add_job(
            func=fetch_and_process_articles,
            trigger="interval",
            minutes=config.FETCH_INTERVAL_MINUTES,
            id='fetch_articles',
            name='Fetch and process RSS articles',
            replace_existing=True
        )

        scheduler.start()
        logger.info(f"Scheduler started: fetching articles every {config.FETCH_INTERVAL_MINUTES} minutes")

        # Run initial fetch
        logger.info("Running initial article fetch...")
        fetch_and_process_articles()


def shutdown_scheduler():
    """Shutdown the scheduler gracefully"""
    if scheduler.running:
        scheduler.shutdown()
        logger.info("Scheduler shut down")


# Register shutdown handler
atexit.register(shutdown_scheduler)


# ============================================================================
# Main
# ============================================================================

if __name__ == '__main__':
    logger.info("=" * 60)
    logger.info("Apple News Recommendation Backend Starting...")
    logger.info("=" * 60)
    logger.info(f"Database: {config.DATABASE_PATH}")
    logger.info(f"Total RSS Feeds: {len(config.ALL_RSS_FEEDS)}")
    logger.info(f"Fetch Interval: {config.FETCH_INTERVAL_MINUTES} minutes")
    logger.info("=" * 60)

    # Start scheduler
    start_scheduler()

    # Run Flask app
    app.run(
        host=config.HOST,
        port=config.PORT,
        debug=config.DEBUG
    )

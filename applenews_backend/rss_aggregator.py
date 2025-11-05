"""
RSS Feed Aggregator
Fetches and parses RSS/Atom feeds from configured sources
"""

import feedparser
import hashlib
import logging
from datetime import datetime
from typing import List, Dict, Optional
from dateutil import parser as date_parser
import config

logging.basicConfig(level=logging.INFO, format=config.LOG_FORMAT)
logger = logging.getLogger(__name__)


class RSSAggregator:
    def __init__(self):
        self.feeds = config.ALL_RSS_FEEDS

    def generate_article_id(self, url: str, title: str) -> str:
        """Generate a unique ID for an article based on URL and title"""
        unique_string = f"{url}:{title}"
        return hashlib.md5(unique_string.encode()).hexdigest()

    def parse_date(self, date_string: str) -> Optional[str]:
        """Parse various RSS date formats into ISO format"""
        if not date_string:
            return None

        try:
            dt = date_parser.parse(date_string)
            return dt.isoformat()
        except Exception as e:
            logger.warning(f"Could not parse date '{date_string}': {e}")
            return None

    def extract_image_url(self, entry) -> Optional[str]:
        """Extract article image from RSS entry"""
        # Try media:content
        if hasattr(entry, 'media_content') and entry.media_content:
            return entry.media_content[0].get('url')

        # Try media:thumbnail
        if hasattr(entry, 'media_thumbnail') and entry.media_thumbnail:
            return entry.media_thumbnail[0].get('url')

        # Try enclosure
        if hasattr(entry, 'enclosures') and entry.enclosures:
            for enclosure in entry.enclosures:
                if enclosure.get('type', '').startswith('image'):
                    return enclosure.get('href')

        # Try links for image
        if hasattr(entry, 'links'):
            for link in entry.links:
                if link.get('type', '').startswith('image'):
                    return link.get('href')

        return None

    def fetch_feed(self, feed_url: str, category: str) -> List[Dict]:
        """
        Fetch and parse a single RSS feed
        Returns list of article dictionaries
        """
        articles = []

        try:
            logger.info(f"Fetching feed: {feed_url}")
            feed = feedparser.parse(feed_url)

            if feed.bozo:  # Feed has parsing issues
                logger.warning(f"Feed parsing warning for {feed_url}: {feed.bozo_exception}")

            # Extract source name from feed
            source_name = feed.feed.get('title', 'Unknown Source')

            for entry in feed.entries[:config.MAX_ARTICLES_PER_FEED]:
                try:
                    # Extract basic fields
                    title = entry.get('title', '').strip()
                    url = entry.get('link', '').strip()

                    if not title or not url:
                        continue

                    # Generate unique ID
                    article_id = self.generate_article_id(url, title)

                    # Extract summary
                    summary = entry.get('summary', entry.get('description', '')).strip()
                    # Remove HTML tags from summary (basic cleanup)
                    import re
                    summary = re.sub(r'<[^>]+>', '', summary)
                    summary = summary[:500] if len(summary) > 500 else summary

                    # Parse publish date
                    published_str = entry.get('published', entry.get('updated', ''))
                    published_at = self.parse_date(published_str)

                    if not published_at:
                        # Use current time if no date available
                        published_at = datetime.now().isoformat()

                    # Extract author
                    author = entry.get('author', None)

                    # Extract image
                    image_url = self.extract_image_url(entry)

                    article = {
                        'id': article_id,
                        'title': title,
                        'summary': summary,
                        'url': url,
                        'source': source_name,
                        'author': author,
                        'published_at': published_at,
                        'image_url': image_url,
                        'topics': [category],  # Will be enhanced by article_processor
                        'keywords': []  # Will be extracted by article_processor
                    }

                    articles.append(article)

                except Exception as e:
                    logger.error(f"Error parsing entry from {feed_url}: {e}")
                    continue

            logger.info(f"Fetched {len(articles)} articles from {feed_url}")

        except Exception as e:
            logger.error(f"Error fetching feed {feed_url}: {e}")

        return articles

    def fetch_all_feeds(self) -> Dict[str, any]:
        """
        Fetch all configured RSS feeds
        Returns dict with articles and statistics
        """
        all_articles = []
        stats = {
            'feeds_processed': 0,
            'feeds_failed': 0,
            'articles_fetched': 0,
            'by_category': {}
        }

        for feed_config in self.feeds:
            feed_url = feed_config['url']
            category = feed_config['category']

            articles = self.fetch_feed(feed_url, category)

            if articles:
                all_articles.extend(articles)
                stats['feeds_processed'] += 1
                stats['articles_fetched'] += len(articles)

                # Count by category
                if category not in stats['by_category']:
                    stats['by_category'][category] = 0
                stats['by_category'][category] += len(articles)
            else:
                stats['feeds_failed'] += 1

        stats['total_feeds'] = len(self.feeds)
        stats['success_rate'] = (stats['feeds_processed'] / stats['total_feeds'] * 100) if stats['total_feeds'] > 0 else 0

        logger.info(f"Aggregation complete: {stats['articles_fetched']} articles from {stats['feeds_processed']}/{stats['total_feeds']} feeds")

        return {
            'articles': all_articles,
            'stats': stats
        }

    def fetch_by_category(self, category: str) -> List[Dict]:
        """Fetch articles from a specific category"""
        articles = []

        for feed_config in self.feeds:
            if feed_config['category'] == category:
                feed_articles = self.fetch_feed(feed_config['url'], category)
                articles.extend(feed_articles)

        return articles


if __name__ == '__main__':
    # Test RSS aggregator
    aggregator = RSSAggregator()

    # Test single feed
    print("Testing single feed fetch...")
    articles = aggregator.fetch_feed(
        'https://techcrunch.com/feed/',
        'technology'
    )
    print(f"Fetched {len(articles)} articles")

    if articles:
        print("\nSample article:")
        sample = articles[0]
        print(f"  Title: {sample['title']}")
        print(f"  Source: {sample['source']}")
        print(f"  URL: {sample['url']}")
        print(f"  Published: {sample['published_at']}")
        print(f"  Summary: {sample['summary'][:100]}...")

    # Test all feeds (commented out to avoid long execution)
    # print("\nTesting all feeds...")
    # result = aggregator.fetch_all_feeds()
    # print(f"Stats: {result['stats']}")

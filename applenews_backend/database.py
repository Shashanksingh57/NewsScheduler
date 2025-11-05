"""
Database models and operations using SQLite
Handles article storage, reading history, and queries
"""

import sqlite3
import json
from datetime import datetime, timedelta
from typing import List, Dict, Optional
import config

class Database:
    def __init__(self, db_path: str = None):
        self.db_path = db_path or config.DATABASE_PATH
        self.init_database()

    def get_connection(self):
        """Get a database connection"""
        conn = sqlite3.connect(self.db_path)
        conn.row_factory = sqlite3.Row  # Return rows as dictionaries
        return conn

    def init_database(self):
        """Initialize database schema"""
        conn = self.get_connection()
        cursor = conn.cursor()

        # Articles table
        cursor.execute('''
            CREATE TABLE IF NOT EXISTS articles (
                id TEXT PRIMARY KEY,
                title TEXT NOT NULL,
                summary TEXT,
                url TEXT NOT NULL,
                source TEXT NOT NULL,
                author TEXT,
                published_at TIMESTAMP NOT NULL,
                fetched_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                image_url TEXT,
                topics TEXT,  -- JSON array of topics
                keywords TEXT,  -- JSON array of keywords
                UNIQUE(url, source)
            )
        ''')

        # Reading history table
        cursor.execute('''
            CREATE TABLE IF NOT EXISTS reading_history (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                article_id TEXT,
                article_title TEXT NOT NULL,
                article_url TEXT,
                source TEXT,
                timestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                liked BOOLEAN DEFAULT 0,
                opened_from_app BOOLEAN DEFAULT 1,
                FOREIGN KEY (article_id) REFERENCES articles(id)
            )
        ''')

        # Create indexes for performance
        cursor.execute('CREATE INDEX IF NOT EXISTS idx_published_at ON articles(published_at DESC)')
        cursor.execute('CREATE INDEX IF NOT EXISTS idx_source ON articles(source)')
        cursor.execute('CREATE INDEX IF NOT EXISTS idx_topics ON articles(topics)')
        cursor.execute('CREATE INDEX IF NOT EXISTS idx_reading_timestamp ON reading_history(timestamp DESC)')

        conn.commit()
        conn.close()

    def insert_article(self, article: Dict) -> bool:
        """
        Insert a single article into the database
        Returns True if inserted, False if duplicate
        """
        conn = self.get_connection()
        cursor = conn.cursor()

        try:
            cursor.execute('''
                INSERT INTO articles (
                    id, title, summary, url, source, author,
                    published_at, image_url, topics, keywords
                ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            ''', (
                article['id'],
                article['title'],
                article.get('summary'),
                article['url'],
                article['source'],
                article.get('author'),
                article['published_at'],
                article.get('image_url'),
                json.dumps(article.get('topics', [])),
                json.dumps(article.get('keywords', []))
            ))

            conn.commit()
            return True
        except sqlite3.IntegrityError:
            # Duplicate article
            return False
        finally:
            conn.close()

    def insert_articles_batch(self, articles: List[Dict]) -> Dict[str, int]:
        """
        Insert multiple articles in a batch
        Returns dict with counts: {inserted, duplicates, errors}
        """
        inserted = 0
        duplicates = 0
        errors = 0

        for article in articles:
            try:
                if self.insert_article(article):
                    inserted += 1
                else:
                    duplicates += 1
            except Exception as e:
                errors += 1
                print(f"Error inserting article: {e}")

        return {
            'inserted': inserted,
            'duplicates': duplicates,
            'errors': errors
        }

    def get_recent_articles(self, limit: int = 100, topic: str = None) -> List[Dict]:
        """
        Get recent articles, optionally filtered by topic
        """
        conn = self.get_connection()
        cursor = conn.cursor()

        if topic:
            query = '''
                SELECT * FROM articles
                WHERE topics LIKE ?
                ORDER BY published_at DESC
                LIMIT ?
            '''
            cursor.execute(query, (f'%"{topic}"%', limit))
        else:
            query = '''
                SELECT * FROM articles
                ORDER BY published_at DESC
                LIMIT ?
            '''
            cursor.execute(query, (limit,))

        articles = []
        for row in cursor.fetchall():
            article = dict(row)
            article['topics'] = json.loads(article['topics']) if article['topics'] else []
            article['keywords'] = json.loads(article['keywords']) if article['keywords'] else []
            articles.append(article)

        conn.close()
        return articles

    def get_articles_by_source(self, source: str, limit: int = 50) -> List[Dict]:
        """Get articles from a specific source"""
        conn = self.get_connection()
        cursor = conn.cursor()

        query = '''
            SELECT * FROM articles
            WHERE source = ?
            ORDER BY published_at DESC
            LIMIT ?
        '''
        cursor.execute(query, (source, limit))

        articles = []
        for row in cursor.fetchall():
            article = dict(row)
            article['topics'] = json.loads(article['topics']) if article['topics'] else []
            article['keywords'] = json.loads(article['keywords']) if article['keywords'] else []
            articles.append(article)

        conn.close()
        return articles

    def search_articles(self, query: str, limit: int = 50) -> List[Dict]:
        """Search articles by title or summary"""
        conn = self.get_connection()
        cursor = conn.cursor()

        sql_query = '''
            SELECT * FROM articles
            WHERE title LIKE ? OR summary LIKE ?
            ORDER BY published_at DESC
            LIMIT ?
        '''
        search_term = f'%{query}%'
        cursor.execute(sql_query, (search_term, search_term, limit))

        articles = []
        for row in cursor.fetchall():
            article = dict(row)
            article['topics'] = json.loads(article['topics']) if article['topics'] else []
            article['keywords'] = json.loads(article['keywords']) if article['keywords'] else []
            articles.append(article)

        conn.close()
        return articles

    def add_reading_history(self, history_item: Dict) -> int:
        """
        Add a reading history entry
        Returns the ID of the inserted row
        """
        conn = self.get_connection()
        cursor = conn.cursor()

        cursor.execute('''
            INSERT INTO reading_history (
                article_id, article_title, article_url, source,
                timestamp, liked, opened_from_app
            ) VALUES (?, ?, ?, ?, ?, ?, ?)
        ''', (
            history_item.get('article_id'),
            history_item['article_title'],
            history_item.get('article_url'),
            history_item.get('source'),
            history_item.get('timestamp', datetime.now().isoformat()),
            history_item.get('liked', False),
            history_item.get('opened_from_app', True)
        ))

        conn.commit()
        row_id = cursor.lastrowid
        conn.close()

        return row_id

    def get_reading_history(self, limit: int = 100, liked_only: bool = False) -> List[Dict]:
        """
        Get reading history with topics and keywords from articles table
        Uses LEFT JOIN to include article metadata for building user preferences
        """
        conn = self.get_connection()
        cursor = conn.cursor()

        # JOIN with articles table to get topics and keywords
        if liked_only:
            query = '''
                SELECT
                    rh.id,
                    rh.article_id,
                    rh.article_title,
                    rh.article_url,
                    rh.source,
                    rh.timestamp,
                    rh.liked,
                    rh.opened_from_app,
                    a.topics,
                    a.keywords
                FROM reading_history rh
                LEFT JOIN articles a ON rh.article_id = a.id
                WHERE rh.liked = 1
                ORDER BY rh.timestamp DESC
                LIMIT ?
            '''
        else:
            query = '''
                SELECT
                    rh.id,
                    rh.article_id,
                    rh.article_title,
                    rh.article_url,
                    rh.source,
                    rh.timestamp,
                    rh.liked,
                    rh.opened_from_app,
                    a.topics,
                    a.keywords
                FROM reading_history rh
                LEFT JOIN articles a ON rh.article_id = a.id
                ORDER BY rh.timestamp DESC
                LIMIT ?
            '''

        cursor.execute(query, (limit,))

        history = []
        for row in cursor.fetchall():
            item = dict(row)
            # Parse JSON arrays for topics and keywords
            item['topics'] = json.loads(item['topics']) if item['topics'] else []
            item['keywords'] = json.loads(item['keywords']) if item['keywords'] else []
            history.append(item)

        conn.close()

        return history

    def get_user_preferences(self) -> Dict:
        """
        Analyze reading history to get user preferences
        Returns favorite topics, sources, and reading patterns
        """
        conn = self.get_connection()
        cursor = conn.cursor()

        # Get favorite sources
        cursor.execute('''
            SELECT source, COUNT(*) as count
            FROM reading_history
            WHERE source IS NOT NULL
            GROUP BY source
            ORDER BY count DESC
            LIMIT 10
        ''')
        favorite_sources = {row['source']: row['count'] for row in cursor.fetchall()}

        # Get liked articles count
        cursor.execute('SELECT COUNT(*) as count FROM reading_history WHERE liked = 1')
        liked_count = cursor.fetchone()['count']

        # Get total reads
        cursor.execute('SELECT COUNT(*) as count FROM reading_history')
        total_reads = cursor.fetchone()['count']

        # Get reading patterns by hour
        cursor.execute('''
            SELECT strftime('%H', timestamp) as hour, COUNT(*) as count
            FROM reading_history
            GROUP BY hour
            ORDER BY count DESC
        ''')
        reading_by_hour = {int(row['hour']): row['count'] for row in cursor.fetchall()}

        conn.close()

        return {
            'favorite_sources': favorite_sources,
            'liked_count': liked_count,
            'total_reads': total_reads,
            'reading_by_hour': reading_by_hour
        }

    def cleanup_old_articles(self, days: int = None):
        """Remove articles older than specified days"""
        days = days or config.ARTICLE_RETENTION_DAYS
        cutoff_date = datetime.now() - timedelta(days=days)

        conn = self.get_connection()
        cursor = conn.cursor()

        cursor.execute('''
            DELETE FROM articles
            WHERE published_at < ?
        ''', (cutoff_date.isoformat(),))

        deleted = cursor.rowcount
        conn.commit()
        conn.close()

        return deleted

    def get_stats(self) -> Dict:
        """Get database statistics"""
        conn = self.get_connection()
        cursor = conn.cursor()

        cursor.execute('SELECT COUNT(*) as count FROM articles')
        total_articles = cursor.fetchone()['count']

        cursor.execute('SELECT COUNT(*) as count FROM reading_history')
        total_reads = cursor.fetchone()['count']

        cursor.execute('SELECT MAX(published_at) as latest FROM articles')
        latest_article = cursor.fetchone()['latest']

        cursor.execute('SELECT COUNT(DISTINCT source) as count FROM articles')
        unique_sources = cursor.fetchone()['count']

        conn.close()

        return {
            'total_articles': total_articles,
            'total_reads': total_reads,
            'latest_article_date': latest_article,
            'unique_sources': unique_sources
        }


if __name__ == '__main__':
    # Test database setup
    db = Database('test_news.db')
    print("Database initialized successfully")

    # Test insert
    test_article = {
        'id': 'test-123',
        'title': 'Test Article',
        'summary': 'This is a test article',
        'url': 'https://example.com/test',
        'source': 'Test Source',
        'published_at': datetime.now().isoformat(),
        'topics': ['technology', 'business'],
        'keywords': ['test', 'example']
    }

    success = db.insert_article(test_article)
    print(f"Article inserted: {success}")

    # Test retrieve
    articles = db.get_recent_articles(limit=1)
    print(f"Retrieved {len(articles)} articles")

    # Test stats
    stats = db.get_stats()
    print(f"Database stats: {stats}")

"""
Recommendation Engine
Scores articles based on user preferences and reading history
"""

import logging
from typing import List, Dict
from collections import defaultdict, Counter
from datetime import datetime, timedelta
import config

logging.basicConfig(level=logging.INFO, format=config.LOG_FORMAT)
logger = logging.getLogger(__name__)


class SimpleRecommender:
    """
    Simple recommendation engine based on user reading history
    Uses weighted scoring: topic match (50%) + source match (30%) + time (10%) + keywords (10%)
    """

    def __init__(self, database):
        self.db = database
        self.user_profile = None

    def build_user_profile(self) -> Dict:
        """
        Build user preference profile from reading history
        Returns dict with favorite topics, sources, keywords, and patterns
        """
        history = self.db.get_reading_history(limit=200)

        if not history:
            logger.info("No reading history found, using default preferences")
            return self._default_profile()

        profile = {
            'favorite_topics': defaultdict(float),
            'favorite_sources': defaultdict(float),
            'favorite_keywords': defaultdict(float),
            'time_preferences': defaultdict(list),
            'liked_count': 0,
            'total_reads': len(history)
        }

        for item in history:
            # Weight liked articles higher
            weight = 2.0 if item.get('liked') else 1.0

            # Track source preferences
            if item.get('source'):
                profile['favorite_sources'][item['source']] += weight

            # Track topic preferences
            topics = item.get('topics', [])
            for topic in topics:
                profile['favorite_topics'][topic] += weight

            # Track keyword preferences
            keywords = item.get('keywords', [])
            for keyword in keywords:
                profile['favorite_keywords'][keyword] += weight

            # Track time-of-day patterns
            timestamp = item.get('timestamp')
            if timestamp:
                try:
                    dt = datetime.fromisoformat(timestamp)
                    hour = dt.hour
                    # Time preferences not yet implemented, placeholder for future
                    profile['time_preferences'][hour].append(item.get('article_title', ''))
                except:
                    pass

            # Count liked articles
            if item.get('liked'):
                profile['liked_count'] += 1

        # Normalize scores (convert to 0-1 range)
        profile['favorite_sources'] = self._normalize_scores(dict(profile['favorite_sources']))
        profile['favorite_topics'] = self._normalize_scores(dict(profile['favorite_topics']))
        profile['favorite_keywords'] = self._normalize_scores(dict(profile['favorite_keywords']))

        logger.info(f"Built user profile from {len(history)} reading history items")

        return dict(profile)

    def _default_profile(self) -> Dict:
        """Return default profile for new users"""
        return {
            'favorite_topics': {},
            'favorite_sources': {},
            'favorite_keywords': {},
            'time_preferences': {},
            'liked_count': 0,
            'total_reads': 0
        }

    def _normalize_scores(self, scores: Dict[str, float]) -> Dict[str, float]:
        """Normalize scores to 0-1 range"""
        if not scores:
            return {}

        max_score = max(scores.values())
        if max_score == 0:
            return scores

        return {key: value / max_score for key, value in scores.items()}

    def score_article(self, article: Dict, user_profile: Dict = None) -> float:
        """
        Score a single article based on user preferences
        Returns score between 0.0 and 1.0
        """
        if user_profile is None:
            user_profile = self.user_profile or self.build_user_profile()

        score = 0.0

        # 1. Topic Match (50% weight)
        article_topics = article.get('topics', [])
        topic_score = 0.0
        for topic in article_topics:
            topic_score += user_profile['favorite_topics'].get(topic, 0)

        if article_topics:
            topic_score = topic_score / len(article_topics)  # Average

        score += topic_score * 0.5

        # 2. Source Match (30% weight)
        source = article.get('source', '')
        source_score = user_profile['favorite_sources'].get(source, 0)
        score += source_score * 0.3

        # 3. Keyword Match (10% weight)
        article_keywords = article.get('keywords', [])
        keyword_score = 0.0
        for keyword in article_keywords:
            keyword_score += user_profile['favorite_keywords'].get(keyword, 0)

        if article_keywords:
            keyword_score = keyword_score / len(article_keywords)

        score += keyword_score * 0.1

        # 4. Freshness (10% weight)
        # More recent articles score higher
        try:
            published = datetime.fromisoformat(article['published_at'])
            age_hours = (datetime.now() - published).total_seconds() / 3600

            if age_hours < 6:
                freshness_score = 1.0
            elif age_hours < 24:
                freshness_score = 0.8
            elif age_hours < 48:
                freshness_score = 0.5
            else:
                freshness_score = 0.2

            score += freshness_score * 0.1
        except:
            score += 0.05  # Default freshness for invalid dates

        return min(score, 1.0)  # Cap at 1.0

    def get_recommendations(self, articles: List[Dict], limit: int = None) -> List[Dict]:
        """
        Score and rank articles for recommendations
        Returns list of articles sorted by score (highest first)
        """
        limit = limit or config.DEFAULT_RECOMMENDATION_LIMIT

        # Build/refresh user profile
        self.user_profile = self.build_user_profile()

        # If no reading history, return articles sorted by freshness
        if self.user_profile['total_reads'] == 0:
            logger.info("No reading history, returning articles by freshness")
            return articles[:limit]

        # Score all articles
        scored_articles = []
        for article in articles:
            score = self.score_article(article, self.user_profile)
            article_with_score = article.copy()
            article_with_score['score'] = round(score, 3)
            scored_articles.append(article_with_score)

        # Sort by score (highest first)
        recommended = sorted(scored_articles, key=lambda x: x['score'], reverse=True)

        logger.info(f"Generated {len(recommended)} recommendations (showing top {limit})")

        return recommended[:limit]

    def get_similar_articles(self, article_id: str, articles: List[Dict], limit: int = 5) -> List[Dict]:
        """
        Find articles similar to a given article
        Based on shared topics and keywords
        """
        # Find the reference article
        reference = next((a for a in articles if a['id'] == article_id), None)
        if not reference:
            return []

        reference_topics = set(reference.get('topics', []))
        reference_keywords = set(reference.get('keywords', []))

        # Score other articles based on similarity
        similar = []
        for article in articles:
            if article['id'] == article_id:
                continue  # Skip the reference article itself

            article_topics = set(article.get('topics', []))
            article_keywords = set(article.get('keywords', []))

            # Calculate similarity (Jaccard similarity)
            topic_similarity = len(reference_topics & article_topics) / len(reference_topics | article_topics) if reference_topics or article_topics else 0
            keyword_similarity = len(reference_keywords & article_keywords) / len(reference_keywords | article_keywords) if reference_keywords or article_keywords else 0

            similarity_score = (topic_similarity * 0.7) + (keyword_similarity * 0.3)

            if similarity_score > 0:
                article_copy = article.copy()
                article_copy['similarity_score'] = round(similarity_score, 3)
                similar.append(article_copy)

        # Sort by similarity
        similar = sorted(similar, key=lambda x: x['similarity_score'], reverse=True)

        return similar[:limit]

    def update_from_feedback(self, article_id: str, feedback: str):
        """
        Update user profile based on explicit feedback (thumbs up/down)
        Future enhancement for Phase 2D
        """
        # Placeholder for future implementation
        logger.info(f"Feedback received for article {article_id}: {feedback}")
        pass


if __name__ == '__main__':
    # Test recommender
    from database import Database

    db = Database('test_news.db')
    recommender = SimpleRecommender(db)

    # Test article scoring
    test_article = {
        'id': 'test-123',
        'title': 'New AI breakthrough in healthcare',
        'summary': 'Researchers develop machine learning model for disease detection',
        'source': 'TechCrunch',
        'published_at': datetime.now().isoformat(),
        'topics': ['technology', 'health'],
        'keywords': ['ai', 'machine', 'learning', 'healthcare', 'disease']
    }

    # Build profile (will be empty without history)
    profile = recommender.build_user_profile()
    print(f"User profile: {profile}")

    # Score article
    score = recommender.score_article(test_article, profile)
    print(f"Article score: {score}")

    # Test recommendations
    articles = [test_article]
    recommendations = recommender.get_recommendations(articles, limit=10)
    print(f"Generated {len(recommendations)} recommendations")

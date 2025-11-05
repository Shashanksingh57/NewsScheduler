"""
Article Processor
Handles NLP tasks: keyword extraction, topic classification, deduplication
"""

import re
import logging
from typing import List, Dict, Set
from collections import Counter
import config

logging.basicConfig(level=logging.INFO, format=config.LOG_FORMAT)
logger = logging.getLogger(__name__)

# Simple stopwords list (common English words to ignore)
STOPWORDS = {
    'a', 'about', 'above', 'after', 'again', 'against', 'all', 'am', 'an', 'and', 'any', 'are',
    'as', 'at', 'be', 'because', 'been', 'before', 'being', 'below', 'between', 'both', 'but',
    'by', 'can', 'cannot', 'could', 'did', 'do', 'does', 'doing', 'down', 'during', 'each', 'few',
    'for', 'from', 'further', 'had', 'has', 'have', 'having', 'he', 'her', 'here', 'hers', 'herself',
    'him', 'himself', 'his', 'how', 'i', 'if', 'in', 'into', 'is', 'it', 'its', 'itself', 'just',
    'me', 'might', 'more', 'most', 'must', 'my', 'myself', 'no', 'nor', 'not', 'now', 'of', 'off',
    'on', 'once', 'only', 'or', 'other', 'our', 'ours', 'ourselves', 'out', 'over', 'own', 'same',
    'she', 'should', 'so', 'some', 'such', 'than', 'that', 'the', 'their', 'theirs', 'them',
    'themselves', 'then', 'there', 'these', 'they', 'this', 'those', 'through', 'to', 'too', 'under',
    'until', 'up', 'very', 'was', 'we', 'were', 'what', 'when', 'where', 'which', 'while', 'who',
    'whom', 'why', 'will', 'with', 'would', 'you', 'your', 'yours', 'yourself', 'yourselves',
    'says', 'said', 'new', 'get', 'make', 'go', 'take'
}


class ArticleProcessor:
    def __init__(self):
        self.topic_keywords = config.TOPIC_KEYWORDS

    def clean_text(self, text: str) -> str:
        """Clean text by removing special characters and normalizing"""
        if not text:
            return ""

        # Convert to lowercase
        text = text.lower()

        # Remove URLs
        text = re.sub(r'http\S+', '', text)

        # Remove special characters but keep spaces
        text = re.sub(r'[^a-z0-9\s]', ' ', text)

        # Remove extra whitespace
        text = ' '.join(text.split())

        return text

    def extract_keywords(self, text: str, top_n: int = 10) -> List[str]:
        """
        Extract keywords from text using simple frequency analysis
        Returns top N most frequent meaningful words
        """
        if not text:
            return []

        # Clean text
        cleaned = self.clean_text(text)

        # Tokenize
        words = cleaned.split()

        # Filter stopwords and short words
        meaningful_words = [
            word for word in words
            if word not in STOPWORDS and len(word) > 3
        ]

        # Count frequencies
        word_counts = Counter(meaningful_words)

        # Return top N
        keywords = [word for word, count in word_counts.most_common(top_n)]

        return keywords

    def classify_topic(self, title: str, summary: str, existing_topics: List[str] = None) -> List[str]:
        """
        Classify article topics based on keywords in title and summary
        Returns list of matching topics
        """
        existing_topics = existing_topics or []

        # Combine title and summary for analysis
        text = f"{title} {summary}".lower()

        detected_topics = set(existing_topics)

        # Check each topic's keywords
        for topic, keywords in self.topic_keywords.items():
            for keyword in keywords:
                if keyword in text:
                    detected_topics.add(topic)
                    break  # One match per topic is enough

        # If no topics detected, use 'general'
        if not detected_topics:
            detected_topics.add('general')

        return list(detected_topics)

    def deduplicate_articles(self, articles: List[Dict]) -> List[Dict]:
        """
        Remove duplicate articles based on title similarity and source
        Returns deduplicated list
        """
        if not articles:
            return []

        seen_keys = set()
        unique_articles = []

        for article in articles:
            # Create a key based on normalized title + source
            normalized_title = self.clean_text(article['title'])
            key = f"{article['source']}:{normalized_title}"

            if key not in seen_keys:
                seen_keys.add(key)
                unique_articles.append(article)
            else:
                logger.debug(f"Duplicate article filtered: {article['title']}")

        removed = len(articles) - len(unique_articles)
        if removed > 0:
            logger.info(f"Removed {removed} duplicate articles")

        return unique_articles

    def process_article(self, article: Dict) -> Dict:
        """
        Process a single article: extract keywords and classify topics
        Modifies and returns the article dict
        """
        title = article.get('title', '')
        summary = article.get('summary', '')
        existing_topics = article.get('topics', [])

        # Extract keywords from title + summary
        combined_text = f"{title} {summary}"
        keywords = self.extract_keywords(combined_text, top_n=10)

        # Classify topics
        topics = self.classify_topic(title, summary, existing_topics)

        # Update article
        article['keywords'] = keywords
        article['topics'] = topics

        return article

    def process_articles_batch(self, articles: List[Dict]) -> List[Dict]:
        """
        Process multiple articles: keywords, topics, deduplication
        Returns processed and deduplicated articles
        """
        logger.info(f"Processing {len(articles)} articles...")

        # Process each article
        processed = []
        for article in articles:
            try:
                processed_article = self.process_article(article)
                processed.append(processed_article)
            except Exception as e:
                logger.error(f"Error processing article '{article.get('title', 'unknown')}': {e}")

        # Deduplicate
        deduplicated = self.deduplicate_articles(processed)

        logger.info(f"Processed {len(deduplicated)} unique articles")

        return deduplicated

    def rank_by_freshness(self, articles: List[Dict]) -> List[Dict]:
        """
        Rank articles by publish date (most recent first)
        """
        from dateutil import parser

        def get_datetime(article):
            try:
                return parser.parse(article['published_at'])
            except:
                return parser.parse('1970-01-01')  # Default for invalid dates

        sorted_articles = sorted(articles, key=get_datetime, reverse=True)
        return sorted_articles


if __name__ == '__main__':
    # Test article processor
    processor = ArticleProcessor()

    # Test keyword extraction
    text = "Apple announces new iPhone with artificial intelligence features and improved camera technology"
    keywords = processor.extract_keywords(text)
    print(f"Keywords: {keywords}")

    # Test topic classification
    title = "Apple releases new MacBook with M3 chip"
    summary = "The latest MacBook Pro features advanced AI capabilities and improved performance"
    topics = processor.classify_topic(title, summary)
    print(f"Topics: {topics}")

    # Test article processing
    test_article = {
        'title': 'Tech startup raises $50M for AI-powered healthcare platform',
        'summary': 'A Silicon Valley startup focused on artificial intelligence in medicine has secured Series B funding',
        'source': 'TechCrunch',
        'topics': []
    }

    processed = processor.process_article(test_article)
    print(f"\nProcessed article:")
    print(f"  Topics: {processed['topics']}")
    print(f"  Keywords: {processed['keywords']}")

    # Test deduplication
    articles = [
        {'title': 'Apple announces new product', 'source': 'TechCrunch'},
        {'title': 'Apple Announces New Product', 'source': 'TechCrunch'},  # Duplicate
        {'title': 'Apple announces new product', 'source': 'The Verge'},  # Different source, keep
    ]

    deduplicated = processor.deduplicate_articles(articles)
    print(f"\nDeduplication: {len(articles)} → {len(deduplicated)} articles")

#!/usr/bin/env python3
"""
Test script to verify topics/keywords are now included in user profile
"""

import sys
import os

# Add backend to path
sys.path.insert(0, os.path.join(os.path.dirname(__file__), 'applenews_backend'))

from database import Database
from recommender import SimpleRecommender
from article_processor import ArticleProcessor
import json
from datetime import datetime

def test_recommendation_fix():
    print("=" * 70)
    print("TESTING RECOMMENDATION ENGINE TOPICS/KEYWORDS FIX")
    print("=" * 70)

    # Initialize components
    db = Database('applenews_backend/news.db')
    recommender = SimpleRecommender(db)
    processor = ArticleProcessor()

    # Test 1: Check if database returns topics/keywords in reading history
    print("\n[TEST 1] Checking if get_reading_history() returns topics/keywords...")
    history = db.get_reading_history(limit=5)

    if not history:
        print("❌ No reading history found. Need to add some test data first.")
        print("\nCreating test data...")

        # Create test articles
        test_articles = [
            {
                'id': 'test-001',
                'title': 'OpenAI Releases GPT-5 with Advanced Reasoning',
                'summary': 'OpenAI has released GPT-5, featuring advanced AI reasoning capabilities and improved natural language understanding.',
                'url': 'https://test.com/gpt5',
                'source': 'TechCrunch',
                'author': 'Test Author',
                'published_at': datetime.now().isoformat(),
                'image_url': None,
                'topics': ['technology', 'ai'],
                'keywords': ['ai', 'openai', 'gpt', 'reasoning', 'model']
            },
            {
                'id': 'test-002',
                'title': 'Apple Announces New iPhone with Revolutionary Features',
                'summary': 'Apple unveils the latest iPhone with groundbreaking technology and improved performance.',
                'url': 'https://test.com/iphone',
                'source': 'The Verge',
                'author': 'Tech Reporter',
                'published_at': datetime.now().isoformat(),
                'image_url': None,
                'topics': ['technology', 'business'],
                'keywords': ['apple', 'iphone', 'tech', 'smartphone', 'innovation']
            },
            {
                'id': 'test-003',
                'title': 'Climate Scientists Make Breakthrough Discovery',
                'summary': 'Researchers discover new method to combat climate change through innovative carbon capture.',
                'url': 'https://test.com/climate',
                'source': 'BBC News',
                'author': 'Science Desk',
                'published_at': datetime.now().isoformat(),
                'image_url': None,
                'topics': ['science', 'environment'],
                'keywords': ['climate', 'research', 'science', 'carbon', 'discovery']
            }
        ]

        # Insert test articles
        result = db.insert_articles_batch(test_articles)
        print(f"✅ Inserted {result['inserted']} test articles")

        # Add reading history
        reading_items = [
            {
                'article_id': 'test-001',
                'article_title': 'OpenAI Releases GPT-5 with Advanced Reasoning',
                'article_url': 'https://test.com/gpt5',
                'source': 'TechCrunch',
                'timestamp': datetime.now().isoformat(),
                'liked': True,  # User liked this one!
                'opened_from_app': True
            },
            {
                'article_id': 'test-002',
                'article_title': 'Apple Announces New iPhone with Revolutionary Features',
                'article_url': 'https://test.com/iphone',
                'source': 'The Verge',
                'timestamp': datetime.now().isoformat(),
                'liked': False,
                'opened_from_app': True
            },
            {
                'article_id': 'test-003',
                'article_title': 'Climate Scientists Make Breakthrough Discovery',
                'article_url': 'https://test.com/climate',
                'source': 'BBC News',
                'timestamp': datetime.now().isoformat(),
                'liked': False,
                'opened_from_app': True
            }
        ]

        for item in reading_items:
            db.add_reading_history(item)

        print(f"✅ Added {len(reading_items)} reading history entries")
        print("\nTest data created. Re-fetching reading history...\n")

        # Fetch again
        history = db.get_reading_history(limit=5)

    if history:
        print(f"✅ Found {len(history)} reading history items")

        # Check first item
        first_item = history[0]
        print(f"\nFirst item details:")
        print(f"  Title: {first_item.get('article_title', 'N/A')}")
        print(f"  Source: {first_item.get('source', 'N/A')}")
        print(f"  Liked: {first_item.get('liked', False)}")

        # Check if topics and keywords are present
        topics = first_item.get('topics', [])
        keywords = first_item.get('keywords', [])

        if topics:
            print(f"  ✅ Topics: {topics}")
        else:
            print(f"  ❌ Topics: MISSING or EMPTY")

        if keywords:
            print(f"  ✅ Keywords: {keywords}")
        else:
            print(f"  ❌ Keywords: MISSING or EMPTY")
    else:
        print("❌ Still no reading history found")
        return False

    # Test 2: Build user profile and check if topics/keywords are included
    print("\n" + "=" * 70)
    print("[TEST 2] Building user profile...")

    profile = recommender.build_user_profile()

    print(f"\nUser Profile Built:")
    print(f"  Total reads: {profile['total_reads']}")
    print(f"  Liked count: {profile['liked_count']}")

    print(f"\n  Favorite sources:")
    for source, score in sorted(profile['favorite_sources'].items(), key=lambda x: x[1], reverse=True):
        print(f"    - {source}: {score:.3f}")

    print(f"\n  Favorite topics:")
    if profile['favorite_topics']:
        for topic, score in sorted(profile['favorite_topics'].items(), key=lambda x: x[1], reverse=True):
            print(f"    - {topic}: {score:.3f}")
        print("  ✅ Topics are being tracked!")
    else:
        print("    ❌ NO TOPICS FOUND - Fix didn't work!")

    print(f"\n  Favorite keywords:")
    if profile['favorite_keywords']:
        # Show top 10
        top_keywords = sorted(profile['favorite_keywords'].items(), key=lambda x: x[1], reverse=True)[:10]
        for keyword, score in top_keywords:
            print(f"    - {keyword}: {score:.3f}")
        print("  ✅ Keywords are being tracked!")
    else:
        print("    ❌ NO KEYWORDS FOUND - Fix didn't work!")

    # Test 3: Score a test article
    print("\n" + "=" * 70)
    print("[TEST 3] Scoring a test article...")

    test_article = {
        'id': 'test-score',
        'title': 'Google Announces New AI Model',
        'summary': 'Google releases advanced AI model with machine learning capabilities',
        'source': 'TechCrunch',
        'published_at': datetime.now().isoformat(),
        'topics': ['technology', 'ai'],
        'keywords': ['ai', 'google', 'model', 'machine', 'learning']
    }

    score = recommender.score_article(test_article, profile)

    print(f"\nTest Article: '{test_article['title']}'")
    print(f"  Source: {test_article['source']}")
    print(f"  Topics: {test_article['topics']}")
    print(f"  Keywords: {test_article['keywords'][:5]}")
    print(f"\n  FINAL SCORE: {score:.3f} ({int(score * 100)}%)")

    if score > 0.3:
        print("  ✅ Scoring is working! (score > 0.3 indicates topics/keywords contributed)")
    else:
        print("  ⚠️  Score is low - might only be using source matching")

    # Summary
    print("\n" + "=" * 70)
    print("SUMMARY")
    print("=" * 70)

    topics_work = bool(profile['favorite_topics'])
    keywords_work = bool(profile['favorite_keywords'])

    if topics_work and keywords_work:
        print("✅ ALL TESTS PASSED!")
        print("   Topics and keywords are now being tracked in user profiles.")
        print("   The recommendation engine is using all 4 scoring factors:")
        print("   - Topic match (50%)")
        print("   - Source match (30%)")
        print("   - Keyword match (10%)")
        print("   - Freshness (10%)")
        return True
    else:
        print("❌ SOME TESTS FAILED")
        if not topics_work:
            print("   - Topics are not being tracked")
        if not keywords_work:
            print("   - Keywords are not being tracked")
        return False

if __name__ == '__main__':
    try:
        success = test_recommendation_fix()
        sys.exit(0 if success else 1)
    except Exception as e:
        print(f"\n❌ ERROR: {e}")
        import traceback
        traceback.print_exc()
        sys.exit(1)

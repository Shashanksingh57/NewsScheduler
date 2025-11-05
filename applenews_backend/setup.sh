#!/bin/bash

# Apple News Backend Setup Script
# Automates installation and initial setup

set -e  # Exit on error

echo "========================================="
echo "Apple News Backend Setup"
echo "========================================="
echo ""

# Check Python version
echo "Checking Python version..."
python3 --version || { echo "Python 3 not found! Please install Python 3.8+"; exit 1; }

# Create virtual environment
echo ""
echo "Creating virtual environment..."
if [ ! -d "venv" ]; then
    python3 -m venv venv
    echo "✓ Virtual environment created"
else
    echo "✓ Virtual environment already exists"
fi

# Activate virtual environment
echo ""
echo "Activating virtual environment..."
source venv/bin/activate

# Install dependencies
echo ""
echo "Installing dependencies..."
pip install --upgrade pip
pip install -r requirements.txt
echo "✓ Dependencies installed"

# Create .env file if it doesn't exist
if [ ! -f ".env" ]; then
    echo ""
    echo "Creating .env file..."
    cat > .env << EOF
# Server Configuration
HOST=0.0.0.0
PORT=5000
DEBUG=False

# Database
DATABASE_PATH=news_articles.db

# Logging
LOG_LEVEL=INFO
EOF
    echo "✓ .env file created"
fi

# Test database setup
echo ""
echo "Testing database setup..."
python -c "from database import Database; db = Database('test_setup.db'); print('✓ Database test passed')"
rm -f test_setup.db

# Test RSS aggregator
echo ""
echo "Testing RSS aggregator (fetching 1 feed)..."
python -c "
from rss_aggregator import RSSAggregator
agg = RSSAggregator()
articles = agg.fetch_feed('https://techcrunch.com/feed/', 'technology')
print(f'✓ RSS aggregator test passed: fetched {len(articles)} articles')
"

echo ""
echo "========================================="
echo "Setup Complete!"
echo "========================================="
echo ""
echo "To start the server:"
echo "  1. source venv/bin/activate"
echo "  2. python server.py"
echo ""
echo "API will be available at: http://localhost:5000"
echo ""

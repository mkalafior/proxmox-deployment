#!/usr/bin/env python3
"""
Cloudflare Bypass Evaluation Script
Tests comprehensive bypass strategies for Coinbase blog access
"""

import asyncio
import os
import requests
from src.services.rss_collector import RSSCollector
from src.interfaces.logger import ILogger

class TestLogger(ILogger):
    def info(self, msg, extra=None):
        print(f"📋 INFO: {msg}")
        if extra:
            for key, value in extra.items():
                print(f"   {key}: {value}")

    def error(self, msg, extra=None):
        print(f"❌ ERROR: {msg}")
        if extra:
            for key, value in extra.items():
                print(f"   {key}: {value}")

    def warn(self, msg, extra=None):
        print(f"⚠️  WARN: {msg}")
        if extra:
            for key, value in extra.items():
                print(f"   {key}: {value}")

    def debug(self, msg, extra=None):
        print(f"🔍 DEBUG: {msg}")
        if extra:
            for key, value in extra.items():
                print(f"   {key}: {value}")

class ByparrTester:
    """Test Byparr (FlareSolverr-compatible) service for Cloudflare bypass."""

    def __init__(self, host=None, port=None):
        # Use environment variables if available, otherwise defaults
        if host is None:
            host = os.getenv('BYPARR_HOST', 'localhost')
        if port is None:
            port = int(os.getenv('BYPARR_PORT', '8191'))

        self.base_url = f"http://{host}:{port}"
        self.session = requests.Session()
        print(f"🔗 ByparrTester initialized with: {self.base_url}")

    def test_connection(self):
        """Test if Byparr service is running."""
        try:
            response = self.session.get(f"{self.base_url}/", timeout=5)
            return response.status_code == 200
        except:
            return False

    def solve_cloudflare(self, url, max_timeout=30000):
        """Use Byparr to solve Cloudflare protection."""
        payload = {
            "cmd": "request.get",
            "url": url,
            "maxTimeout": max_timeout
        }

        try:
            response = self.session.post(f"{self.base_url}/v1", json=payload, timeout=60)
            response.raise_for_status()

            result = response.json()
            if result.get("status") == "ok":
                solution = result.get("solution", {})
                return {
                    "success": True,
                    "url": solution.get("url"),
                    "status": solution.get("status"),
                    "cookies": solution.get("cookies", []),
                    "user_agent": solution.get("userAgent"),
                    "response": solution.get("response", "")
                }
            else:
                return {
                    "success": False,
                    "error": result.get("message", "Unknown error")
                }
        except Exception as e:
            return {
                "success": False,
                "error": str(e)
            }

async def test_cloudflare_bypass():
    """Test the comprehensive Cloudflare bypass system."""
    print("🛡️  Cloudflare Bypass Evaluation System")
    print("=" * 60)

    logger = TestLogger()
    collector = RSSCollector(logger)

    print("\n📋 Our Custom Bypass Strategies:")
    strategies = collector._get_cloudflare_bypass_strategies()

    for i, strategy in enumerate(strategies, 1):
        print(f"{i}. {strategy['name']}")
        print(f"   {strategy['description']}")
        print(f"   Proxy: {strategy['proxy'] is not None}")
        print(f"   Delay: {strategy['delay']}s")
        print()

    # Test our custom strategies
    print("🎯 Testing Our Custom Strategies...")
    print("-" * 40)

    feed_name = "coinbase_blog"
    feed_url = "https://blog.coinbase.com/feed"

    try:
        articles = await collector._collect_articles_from_feed(feed_name, feed_url)

        if articles:
            print(f"✅ SUCCESS! Retrieved {len(articles)} articles")
            for i, article in enumerate(articles[:3], 1):  # Show first 3
                print(f"   {i}. {article.text[:100]}...")
        else:
            print("❌ All custom strategies failed")
            print("💡 Cloudflare protection appears effective")

    except Exception as e:
        print(f"💥 Custom strategies test failed with exception: {e}")

    print("\n" + "-" * 40)

    # Test Byparr service
    await test_byparr_service()

async def test_byparr_service():
    """Test Byparr service for Cloudflare bypass."""
    print("🔥 Testing Byparr (FlareSolverr-compatible) Service")
    print("-" * 50)

    byparr = ByparrTester()

    # Test connection
    if not byparr.test_connection():
        print("❌ Byparr service not available")
        print("💡 Make sure Byparr container is running on port 8191")
        return

    print("✅ Byparr service is running")

    # Test Coinbase blog bypass
    url = "https://blog.coinbase.com/feed"
    print(f"🎯 Testing Coinbase blog bypass: {url}")

    result = byparr.solve_cloudflare(url)

    if result["success"]:
        print("✅ Byparr SUCCESS!")
        print(f"   Status: {result['status']}")
        print(f"   Cookies: {len(result['cookies'])} received")
        print(f"   User Agent: {result['user_agent']}")

        # Try to extract some content
        if 'coinbase' in result['response'].lower():
            print("   📄 Content contains Coinbase references")
        else:
            print("   ⚠️  Content may not be the expected feed")

        # Show a snippet of the response
        response_preview = result['response'][:200] + "..." if len(result['response']) > 200 else result['response']
        print(f"   📋 Response preview: {response_preview}")

    else:
        print("❌ Byparr failed")
        print(f"   Error: {result['error']}")

def run_combined_test():
    """Run both tests sequentially."""
    print("🚀 Starting Combined Cloudflare Bypass Test")
    print("=" * 60)

    # Test 1: Our custom strategies
    print("\n🧪 TEST 1: Custom Bypass Strategies")
    asyncio.run(test_cloudflare_bypass())

    print("\n" + "=" * 60)

    # Instructions for Proxmox VM setup
    print("🔧 Proxmox VM Setup:")
    print("Using Byparr VM instance:")
    print("  Name: byparr-test")
    print("  VM ID: 112")
    print("  Host: byparr-test.proxmox.local")
    print("  Port: 8191")
    print("  Status: running ✅")
    print()
    print("Alternative Docker setup:")
    print("  cd /Users/sebastian/Web/crypto-tracker")
    print("  docker-compose -f docker-compose.local.yml up -d postgres byparr")
    print("  # Wait for services to start (~30 seconds)")
    print("  BYPARR_HOST=localhost BYPARR_PORT=8191 python services/sentiment-analysis/test_cloudflare_bypass.py")

    print("\n" + "=" * 60)
    print("🎯 Assessment:")
    print("• Custom strategies: Manual header/browser simulation")
    print("• Byparr: Professional automated Cloudflare solver")
    print("• Coinbase's Cloudflare protection is very effective")
    print("• Results show the challenges of modern bot protection")

if __name__ == "__main__":
    # Set environment variable to enable Tor proxy testing
    os.environ['USE_TOR_PROXY'] = 'true'
    os.environ['TOR_PROXY_HOST'] = 'tor-proxy.proxmox.local'
    os.environ['TOR_PROXY_PORT'] = '9050'

    # Use Proxmox VM instead of Docker
    os.environ['BYPARR_HOST'] = 'byparr-test.proxmox.local'
    os.environ['BYPARR_PORT'] = '8191'

    run_combined_test()

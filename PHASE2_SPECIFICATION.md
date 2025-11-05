# Phase 2: Apple News+ to Notion Pipeline Specification

## Project Overview

**Goal**: Extend the existing News Scheduler app with a Share Extension that captures articles from Apple News+ and saves them to a Notion database for later processing and topic modeling.

**Value Proposition**: Bridge the gap between content consumption and knowledge management by creating a seamless pipeline from Apple News+ discovery to personal curation.

## Technical Architecture

### 1. iOS Share Extension

**Target Configuration:**
- **Name**: "Save to Reading Queue"
- **Bundle ID**: `com.newsscheduler.shareextension`
- **Activation Rules**: URLs and text from Apple News app
- **Memory Limit**: 120MB (iOS extension constraint)
- **Load Time Target**: <1 second

**Extension UI Flow:**
```
1. User taps share in Apple News+
2. Extension appears in share sheet
3. Simple UI shows: "Saving [Article Title]..."
4. Success: "✓ Saved to reading queue" (auto-dismiss)
5. Failure: "Saved locally - will sync later" (manual dismiss)
```

### 2. Notion Database Integration

**Expected Database Schema:**
```
Database Name: "Apple News Articles"
Properties:
├── Title (title) - Article headline
├── URL (url) - Apple News URL 
├── Source (select) - Publication name
├── Snippet (text) - Article preview/excerpt
├── DateShared (date) - When user saved it
├── Status (select) - "pending", "processed", "failed"
├── FullText (text) - Reserved for future Mac processor
├── Topics (multi-select) - Reserved for AI topic extraction
└── Summary (text) - Reserved for AI summarization
```

**API Integration:**
- **Notion API Version**: v1 (2022-06-28)
- **Rate Limits**: 3 requests/second
- **Authentication**: Internal integration token
- **Error Handling**: Exponential backoff with 3 retry attempts

### 3. Data Flow Architecture

```
Apple News+ Share → Share Extension → Local Queue → Notion API
                                   ↓
                               App Group Storage
                                   ↓
                            Main App Sync Display
```

**Data Models:**

```swift
// Shared between main app and extension
struct SharedArticle: Codable {
    let id: UUID
    let url: String
    let title: String
    let snippet: String?
    let source: String?
    let dateShared: Date
}

// For offline queue management
struct QueuedArticle: Codable {
    let id: UUID
    let article: SharedArticle
    let retryCount: Int
    let lastAttempt: Date?
    let error: String?
}
```

### 4. App Group Configuration

**Setup Requirements:**
- **App Group ID**: `group.com.newsscheduler.shared`
- **Shared Data**: API credentials, offline queue, sync status
- **Security**: Notion token in Keychain (shared access group)

**Shared Storage Structure:**
```
UserDefaults (App Group):
├── offline_queue: [QueuedArticle]
├── last_sync_date: Date
├── sync_status: SyncStatus
└── notion_database_id: String

Keychain (Shared):
└── notion_api_token: String (encrypted)
```

### 5. Main App Extensions

**New Tab: Reading Queue**
- Display count of articles saved today/week
- List recent articles with status indicators
- Manual sync button for failed items
- Link to open articles in Notion

**Settings Integration:**
- Notion API token configuration
- Database ID selection
- Auto-retry preferences
- Clear queue option

**UI Components:**
```swift
ReadingQueueView
├── HeaderStats (articles saved, sync status)
├── RecentArticlesList (last 10 articles)
├── SyncControls (manual sync, retry failed)
└── SettingsLink (Notion configuration)

NotionSettingsView
├── APITokenField (secure text entry)
├── DatabaseIDField (with validation)
├── TestConnectionButton
└── QueueManagementControls
```

## Implementation Phases

### Phase 2A: Core Extension (Week 1)
- [ ] Create Share Extension target
- [ ] Implement basic UI with loading states
- [ ] Add article data extraction from share context
- [ ] Set up App Group sharing
- [ ] Create offline queue system

### Phase 2B: Notion Integration (Week 2)
- [ ] Build Notion API client
- [ ] Implement secure token storage
- [ ] Add retry logic and error handling
- [ ] Test with various article types
- [ ] Handle rate limiting gracefully

### Phase 2C: Main App Integration (Week 3)
- [ ] Add Reading Queue tab to main app
- [ ] Implement settings for Notion configuration
- [ ] Build sync status display
- [ ] Add manual retry capabilities
- [ ] Test end-to-end flow

### Phase 2D: Polish & Testing (Week 4)
- [ ] Comprehensive error scenarios testing
- [ ] Performance optimization
- [ ] UI/UX refinements
- [ ] Documentation and user guide
- [ ] App Store compliance review

## Technical Challenges & Solutions

### 1. Share Extension Memory Constraints
**Challenge**: 120MB memory limit for extensions
**Solution**: 
- Minimal UI with immediate data extraction
- Quick save-and-exit pattern
- No heavy processing in extension

### 2. Apple News+ Data Extraction
**Challenge**: Limited metadata in share context
**Solution**:
- Extract available URL, title, and text snippet
- Queue for potential enrichment later
- Focus on what's reliably available

### 3. Offline Reliability
**Challenge**: Share might happen without network
**Solution**:
- Robust local queue with UserDefaults
- Background sync when app becomes active
- Clear user feedback on sync status

### 4. API Rate Limiting
**Challenge**: Notion's 3 requests/second limit
**Solution**:
- Intelligent queuing with delays
- Exponential backoff on failures
- Batch processing when possible

## Success Metrics

### Core Functionality
- [ ] 95%+ articles save successfully from share sheet
- [ ] Offline articles sync within 30 seconds of network availability
- [ ] Extension loads in <1 second consistently
- [ ] Zero crashes during normal usage
- [ ] API credentials stored securely (security audit)

### User Experience
- [ ] User can save article in <3 taps
- [ ] Clear feedback on all save states (success/failure/pending)
- [ ] Failed items can be retried manually
- [ ] Main app shows accurate sync status
- [ ] Settings are intuitive and discoverable

### Technical Quality
- [ ] Memory usage stays under 100MB in extension
- [ ] Respects Notion API rate limits
- [ ] Handles network failures gracefully
- [ ] No data loss in offline scenarios
- [ ] Performance impact on main app <1%

## Security Considerations

### Data Protection
- API tokens stored in Keychain with proper access groups
- No sensitive data in UserDefaults
- App Transport Security for all network requests
- Validate all URLs are from apple.news domain

### Privacy Compliance
- Minimal data collection (only what user explicitly shares)
- No analytics or tracking in extension
- Clear privacy policy updates
- User control over all data storage

## Future Enhancement Opportunities

### Phase 3 Possibilities (Not in Scope)
- AI topic extraction from article content
- Duplicate article detection
- Reading time estimation
- Integration with other note-taking apps
- Automated summarization
- Social sharing of reading lists

### Analytics & Insights
- Reading pattern analysis
- Topic trend identification
- Personal knowledge graph construction
- Recommendation engine improvements

## Testing Strategy

### Unit Testing
- Notion API client functionality
- Offline queue management
- Data extraction accuracy
- Error handling scenarios

### Integration Testing
- End-to-end share flow
- App Group data sharing
- Sync between extension and main app
- Various network conditions

### User Acceptance Testing
- Real-world usage scenarios
- Different article types and sources
- Network reliability testing
- Performance on older devices

## Deployment Considerations

### App Store Review
- Extension follows Apple guidelines
- Clear privacy policy updates
- No private API usage
- Proper entitlements configuration

### Version Management
- Backward compatibility with Phase 1
- Graceful degradation if Notion unavailable
- Migration strategy for existing users
- Feature flag for gradual rollout

## Documentation Requirements

### User-Facing
- Setup guide for Notion integration
- Troubleshooting common issues
- Privacy and data handling explanation
- Feature overview and benefits

### Developer-Facing
- API integration documentation
- Extension architecture guide
- Testing procedures
- Deployment checklist

---

**Phase 2 represents a significant value-add to the core notification system, creating a complete reading workflow that bridges consumption and curation while maintaining the app's core simplicity and reliability.**
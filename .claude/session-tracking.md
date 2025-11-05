# Session Tracking Instructions

## Auto-Summary Commands
When user indicates session end ("I'm done for the day", "closing for now", etc.):

1. **Create/Update PROGRESS.md** with:
   - Current development status
   - Completed features and files
   - Next priorities
   - Architecture decisions
   - Any blockers or important notes

2. **Session Summary Format**:
   ```
   ## Session [Date] Summary
   **Completed:**
   - [List of completed items]
   
   **Files Created/Modified:**
   - [File paths with brief description]
   
   **Next Session Priorities:**
   - [Ordered list of next tasks]
   
   **Notes/Decisions:**
   - [Important architectural or design decisions]
   ```

3. **Maintain Live Progress Document** that serves as project status for future sessions

## Development Context
- Project: Apple News+ Smart Notification System
- Platform: iOS 16.0+ with SwiftUI
- Architecture: Local-only, privacy-first
- Core Flow: Select topics → Schedule notifications → Deep link to Apple News+
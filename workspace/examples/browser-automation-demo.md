# Browser Automation Demo

This demonstrates OpenClaw's browser automation capabilities.

## Example Tasks

1. **Page Navigation**
   - "Navigate to https://example.com and tell me what's on the page"
   - "Go to Wikipedia and search for 'OpenClaw'"

2. **Content Extraction**
   - "Visit https://news.ycombinator.com and summarize the top stories"
   - "Extract the main content from a webpage"

3. **Form Interaction**
   - "Fill out a form on a website"
   - "Click buttons and navigate through a site"

## Configuration

The browser runs in headless mode by default. To enable visible browser:
1. Edit `config/openclaw.json`
2. Set `tools.browser.headless: false`
3. Restart the container

Note: Visible browser requires X11 forwarding or VNC in Docker.

## Expected Behavior

When using browser automation:
1. Agent opens a browser instance
2. Navigates to the specified URL
3. Performs requested actions
4. Extracts and returns information

## Try It

Ask: "Navigate to https://example.com and summarize what you see"

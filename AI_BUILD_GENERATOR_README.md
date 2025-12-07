# AI Build Generator for Path of Building (PoE2)

## Overview
This integration adds Google Gemini AI-powered build generation to Path of Building. The AI can create build concepts based on natural language descriptions, making it easier to start theorycrafting new characters.

## Features
- **Natural Language Build Requests**: Describe your build idea in plain English
- **Intelligent Build Generation**: AI suggests class, ascendancy, key passives, and skills
- **One-Click Application**: Apply generated builds directly to your current character
- **Detailed Explanations**: Get insights into why the AI made specific choices

## Setup Instructions

### 1. Get a Google Gemini API Key
1. Visit [Google AI Studio](https://aistudio.google.com/app/apikey)
2. Sign in with your Google account
3. Click "Create API Key"
4. Copy your API key

### 2. Configure Path of Building
1. Open Path of Building
2. Click "Options" in the bottom left
3. Find the "Google Gemini API Key" field
4. Paste your API key
5. Click "Save"

## How to Use

### Accessing the AI Build Tab
1. Open or create a build
2. Click the "AI Build" button in the tab bar (next to "Party")

### Creating a Build
1. In the text box, describe your desired build. Be specific about:
   - **Main Skills**: What skills do you want to use?
   - **Damage Type**: Physical, fire, cold, lightning, chaos?
   - **Defense**: Life, energy shield, evasion, armor?
   - **Playstyle**: Melee, ranged, spell caster, minions?
   - **Special Mechanics**: Any specific keystones or mechanics?

2. Click "Generate Build"
3. Wait for the AI to process (usually 5-10 seconds)
4. Review the generated build concept
5. Click "Apply to Build" to set the class and basic parameters

### Example Requests

**Melee Physical:**
```
Create a melee warrior using Earthquake with impale support, 
focusing on physical damage and armor. Use resolute technique 
and prioritize area damage and stun.
```

**Cold Spellcaster:**
```
Build a cold spellcaster using Ice Nova with high energy shield 
and freeze chance. Focus on critical strikes and spell damage.
```

**Minion Necromancer:**
```
Make a minion necromancer with lots of zombies and spectres. 
Use chaos resistance and life-based defenses. Focus on minion 
damage and survivability.
```

**Bow Attack:**
```
Create a bow character using Lightning Arrow with conversion 
to cold. Focus on evasion and dodge, with high attack speed 
and projectile damage.
```

## What Gets Applied

When you click "Apply to Build", the following are automatically set:
- ✅ Character class
- ✅ Ascendancy class
- ✅ Character level
- ✅ Build name

### Auto-Allocate Passive Nodes (New!)

With the **"Auto-allocate passive nodes"** checkbox enabled (default), the system will:
- ✅ Automatically find and allocate keystones recommended by AI
- ✅ Automatically find and allocate notable passives
- ✅ Calculate efficient paths between nodes
- ✅ Respect your character level point limits
- ✅ Show detailed report of what was allocated

**The auto-allocation will:**
- Find nodes by name (even with slight variations)
- Path from your class start node to each target
- Allocate connecting nodes to reach keystones/notables
- Stop if point limit is reached
- Report any nodes it couldn't find or allocate

**You still need to manually:**
- ⚠️ Review and adjust the allocated nodes
- ⚠️ Fill in remaining points with efficient small nodes
- ⚠️ Add gems and set up socket groups
- ⚠️ Configure items and equipment
- ⚠️ Adjust configuration options

**Uncheck "Auto-allocate passive nodes" if you prefer to:**
- Manually allocate all nodes yourself
- Use your own pathing strategy
- Have full control over point allocation

## Tips for Best Results

### Be Specific
- ❌ Bad: "make a strong build"
- ✅ Good: "create a fire damage spell caster using Fireball with ignite proliferation"

### Mention Key Features
- Include specific skills you want
- Specify damage types
- Mention important keystones if you have preferences
- Note any unique mechanics you want to leverage

### Iterate
If the first result isn't perfect:
- Click "Clear" and try rewording your request
- Be more specific about what you want
- Ask for variations: "same build but with more defense"

## Limitations

### Current Constraints
- AI generates **concepts** and allocates major keystones/notables
- Auto-allocation uses efficient pathing but may not be optimal
- Does not allocate small stat nodes (you choose these)
- Cannot place jewels or allocate jewel socket passives
- Cannot generate specific gear recommendations with exact mods
- May suggest skills or nodes not available in current game version
- Requires active internet connection

### API Limits
- Google Gemini free tier has rate limits
- If you hit limits, wait a few minutes before trying again
- Consider upgrading your Google AI Studio plan for heavy use

## Troubleshooting

### "API Key Not Configured"
- Go to Options and add your API key
- Make sure you copied the entire key without extra spaces

### "API Error (code 403)"
- Your API key may be invalid
- Generate a new key at [Google AI Studio](https://aistudio.google.com/app/apikey)

### "API Error (code 429)"
- You've hit the rate limit
- Wait a few minutes and try again
- Consider reducing request frequency

### "Failed to parse build data"
- The AI's response wasn't in the expected format
- Try simplifying your request
- Try again - AI responses can vary

### Build doesn't make sense
- AI is providing suggestions, not guarantees
- Use it as a starting point for your theorycrafting
- Adjust and modify based on your knowledge

### Node not allocated / Path seems inefficient
- Auto-allocation uses breadth-first search for shortest paths
- Some nodes may not be found due to name variations
- AI might suggest nodes that don't exist in current version
- You can manually adjust the tree after auto-allocation
- Uncheck "Auto-allocate" if you prefer full manual control

### Too many / Not enough nodes allocated
- AI respects your character level point limits
- High priority nodes (keystones) are allocated first
- Lower priority nodes (notables) are allocated after
- If points run out, remaining nodes won't be allocated
- Check the allocation report for details

## Privacy & Data

- Your build requests are sent to Google's servers
- Google may use requests to improve their AI (per their terms)
- Your API key is stored locally in Path of Building settings
- No build data is shared without your explicit action

## Cost

- Google Gemini has a **free tier** with generous limits
- Typical build generation uses ~1000-2000 tokens
- Free tier includes 15 requests per minute
- Paid tiers available for heavy users

## Support & Feedback

If you encounter issues:
1. Check the console (Ctrl + ~ in dev mode) for error messages
2. Verify your API key is correct
3. Try a simpler build request
4. Check your internet connection

## Technical Details

### API Model
- Uses: `gemini-1.5-flash` (fast, cost-effective)
- Temperature: 0.7 (balanced creativity/consistency)
- Max tokens: 8192 (detailed responses)

### Files Added
- `src/Modules/GeminiAPI.lua` - API integration
- `src/Classes/AIBuildTab.lua` - UI tab
- Modified: `src/Modules/Main.lua` - Settings storage
- Modified: `src/Modules/Build.lua` - Tab integration

## Future Enhancements

Potential future features:
- ✅ ~~Passive tree auto-allocation~~ **IMPLEMENTED!**
- Smart small node allocation for optimization
- Jewel socket allocation and jewel recommendations
- Gem link suggestions with specific supports
- Gear recommendation with specific mods
- Multiple build variations from one request
- Build comparison and optimization
- Integration with build import/export
- Skill gem setup in socket groups

---

**Enjoy creating builds with AI assistance! Remember: the AI provides ideas, but you're the builder!** 🎮

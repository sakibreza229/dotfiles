pragma Singleton
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import "../daemon/theme"

Scope {
    id: emojiTool

    property bool isOpen: false
    property string activeTab: "emojis" // "emojis" | "kaomojis"
    property string activeCategory: "All"
    property string searchQuery: ""
    property string lastCopied: ""

    readonly property var emojiCategories: [
        "All", "Smileys", "People", "Animals", "Food", "Travel", "Activities", "Objects", "Symbols"
    ]

    readonly property var kaomojiCategories: [
        "All", "Happy", "Love", "Sad", "Angry", "Shrug", "Cute"
    ]

    readonly property var emojiData: [
        // Smileys & Emotion
        { v: "😀", c: "Smileys", k: "grinning smile happy" },
        { v: "😃", c: "Smileys", k: "smiley happy joy" },
        { v: "😄", c: "Smileys", k: "smile laugh happy" },
        { v: "😁", c: "Smileys", k: "grin teeth happy" },
        { v: "😆", c: "Smileys", k: "laugh xd satisfied" },
        { v: "😅", c: "Smileys", k: "sweat smile nervous" },
        { v: "🤣", c: "Smileys", k: "rofl laugh floor" },
        { v: "😂", c: "Smileys", k: "joy tears laugh cry" },
        { v: "🙂", c: "Smileys", k: "slight smile" },
        { v: "🙃", c: "Smileys", k: "upside down silly" },
        { v: "😉", c: "Smileys", k: "wink flirt" },
        { v: "😊", c: "Smileys", k: "blush warm smile" },
        { v: "😇", c: "Smileys", k: "angel halo innocent" },
        { v: "🥰", c: "Smileys", k: "hearts love adore" },
        { v: "😍", c: "Smileys", k: "heart eyes love" },
        { v: "🤩", c: "Smileys", k: "star struck wow" },
        { v: "😘", c: "Smileys", k: "kiss blow love" },
        { v: "😋", c: "Smileys", k: "yum tongue delicious" },
        { v: "😛", c: "Smileys", k: "tongue playful" },
        { v: "😜", c: "Smileys", k: "wink tongue crazy" },
        { v: "🤪", c: "Smileys", k: "zany goofy" },
        { v: "🤗", c: "Smileys", k: "hug warm" },
        { v: "🤭", c: "Smileys", k: "giggle oops" },
        { v: "🤫", c: "Smileys", k: "shh quiet secret" },
        { v: "🤔", c: "Smileys", k: "think hmm wonder" },
        { v: "🤐", c: "Smileys", k: "zipper mouth quiet" },
        { v: "🤨", c: "Smileys", k: "raised eyebrow sus" },
        { v: "😐", c: "Smileys", k: "neutral meh" },
        { v: "😑", c: "Smileys", k: "expressionless blank" },
        { v: "😶", c: "Smileys", k: "no mouth silent" },
        { v: "😏", c: "Smileys", k: "smirk smug" },
        { v: "😒", c: "Smileys", k: "unamused annoyed" },
        { v: "🙄", c: "Smileys", k: "eyeroll whatever" },
        { v: "😬", c: "Smileys", k: "grimace awkward" },
        { v: "😌", c: "Smileys", k: "relieved calm" },
        { v: "😔", c: "Smileys", k: "pensive sad" },
        { v: "😪", c: "Smileys", k: "sleepy tired" },
        { v: "😴", c: "Smileys", k: "sleep zzz" },
        { v: "😷", c: "Smileys", k: "mask sick" },
        { v: "🤒", c: "Smileys", k: "fever sick" },
        { v: "🤮", c: "Smileys", k: "vomit gross" },
        { v: "🥵", c: "Smileys", k: "hot sweat" },
        { v: "🥶", c: "Smileys", k: "cold freeze" },
        { v: "🤯", c: "Smileys", k: "mind blown explode" },
        { v: "🥳", c: "Smileys", k: "party celebrate" },
        { v: "😎", c: "Smileys", k: "cool sunglasses" },
        { v: "🤓", c: "Smileys", k: "nerd geek glasses" },
        { v: "🧐", c: "Smileys", k: "monocle inspect" },
        { v: "😕", c: "Smileys", k: "confused" },
        { v: "😟", c: "Smileys", k: "worried" },
        { v: "😮", c: "Smileys", k: "open mouth surprised" },
        { v: "😳", c: "Smileys", k: "flushed embarrassed" },
        { v: "🥺", c: "Smileys", k: "pleading puppy eyes" },
        { v: "😭", c: "Smileys", k: "sob cry loud" },
        { v: "😱", c: "Smileys", k: "scream shock" },
        { v: "😤", c: "Smileys", k: "triumph hmph" },
        { v: "😡", c: "Smileys", k: "rage angry mad" },
        { v: "🤬", c: "Smileys", k: "cursing swear" },
        { v: "💀", c: "Smileys", k: "skull dead Rip" },
        { v: "👻", c: "Smileys", k: "ghost boo" },
        { v: "👾", c: "Smileys", k: "alien game space" },
        { v: "🤖", c: "Smileys", k: "robot bot ai" },

        // People & Body
        { v: "👋", c: "People", k: "wave hello bye" },
        { v: "🤚", c: "People", k: "raised back hand" },
        { v: "🖐️", c: "People", k: "hand fingers" },
        { v: "✋", c: "People", k: "stop high five" },
        { v: "👌", c: "People", k: "ok nice" },
        { v: "✌️", c: "People", k: "peace victory" },
        { v: "🤞", c: "People", k: "crossed fingers luck" },
        { v: "🤟", c: "People", k: "love you gesture" },
        { v: "🤘", c: "People", k: "rock horns" },
        { v: "🤙", c: "People", k: "call me shaka" },
        { v: "👈", c: "People", k: "point left" },
        { v: "👉", c: "People", k: "point right" },
        { v: "👆", c: "People", k: "point up" },
        { v: "👇", c: "People", k: "point down" },
        { v: "👍", c: "People", k: "thumbs up like yes" },
        { v: "👎", c: "People", k: "thumbs down dislike no" },
        { v: "✊", c: "People", k: "fist power" },
        { v: "👊", c: "People", k: "punch bump" },
        { v: "👏", c: "People", k: "clap bravo" },
        { v: "🙌", c: "People", k: "hooray hands" },
        { v: "🤝", c: "People", k: "handshake deal" },
        { v: "🙏", c: "People", k: "pray please thanks" },
        { v: "💪", c: "People", k: "muscle strong flex" },
        { v: "🧠", c: "People", k: "brain smart think" },
        { v: "👀", c: "People", k: "eyes look watch" },

        // Animals & Nature
        { v: "🐶", c: "Animals", k: "dog puppy" },
        { v: "🐱", c: "Animals", k: "cat kitty" },
        { v: "🐭", c: "Animals", k: "mouse" },
        { v: "🐰", c: "Animals", k: "rabbit bunny" },
        { v: "🦊", c: "Animals", k: "fox" },
        { v: "🐻", c: "Animals", k: "bear" },
        { v: "🐼", c: "Animals", k: "panda" },
        { v: "🐸", c: "Animals", k: "frog pepe" },
        { v: "🐧", c: "Animals", k: "penguin linux tux" },
        { v: "🦅", c: "Animals", k: "eagle" },
        { v: "🦋", c: "Animals", k: "butterfly" },
        { v: "🐝", c: "Animals", k: "bee" },
        { v: "🐢", c: "Animals", k: "turtle slow" },
        { v: "🐙", c: "Animals", k: "octopus" },
        { v: "🦈", c: "Animals", k: "shark" },
        { v: "🌸", c: "Animals", k: "cherry blossom flower" },
        { v: "🌹", c: "Animals", k: "rose flower" },
        { v: "🌻", c: "Animals", k: "sunflower" },
        { v: "🌲", c: "Animals", k: "tree pine" },
        { v: "🍀", c: "Animals", k: "clover luck" },
        { v: "🌙", c: "Animals", k: "moon night" },
        { v: "⭐", c: "Animals", k: "star" },
        { v: "🌟", c: "Animals", k: "glowing star" },
        { v: "⚡", c: "Animals", k: "lightning bolt flash" },
        { v: "🔥", c: "Animals", k: "fire flame lit hot" },
        { v: "❄️", c: "Animals", k: "snow cold" },
        { v: "🌊", c: "Animals", k: "wave ocean" },

        // Food & Drink
        { v: "🍎", c: "Food", k: "apple fruit" },
        { v: "🍓", c: "Food", k: "strawberry" },
        { v: "🍉", c: "Food", k: "watermelon" },
        { v: "🍌", c: "Food", k: "banana" },
        { v: "🥑", c: "Food", k: "avocado" },
        { v: "🍕", c: "Food", k: "pizza" },
        { v: "🍔", c: "Food", k: "burger" },
        { v: "🍟", c: "Food", k: "fries" },
        { v: "🌮", c: "Food", k: "taco" },
        { v: "🍜", c: "Food", k: "ramen noodles" },
        { v: "🍣", c: "Food", k: "sushi" },
        { v: "🍩", c: "Food", k: "donut" },
        { v: "🍪", c: "Food", k: "cookie" },
        { v: "🎂", c: "Food", k: "cake birthday" },
        { v: "☕", c: "Food", k: "coffee tea cafe" },
        { v: "🍵", c: "Food", k: "matcha tea" },
        { v: "🍺", c: "Food", k: "beer" },

        // Travel & Places
        { v: "🚀", c: "Travel", k: "rocket launch ship" },
        { v: "✈️", c: "Travel", k: "airplane flight" },
        { v: "🚗", c: "Travel", k: "car" },
        { v: "🚲", c: "Travel", k: "bike bicycle" },
        { v: "🏠", c: "Travel", k: "house home" },
        { v: "🏙️", c: "Travel", k: "cityscape" },
        { v: "⛰️", c: "Travel", k: "mountain" },
        { v: "🏖️", c: "Travel", k: "beach" },
        { v: "🌍", c: "Travel", k: "earth globe world" },

        // Activities
        { v: "🎮", c: "Activities", k: "game controller" },
        { v: "🎯", c: "Activities", k: "target bullseye goal" },
        { v: "🎨", c: "Activities", k: "art palette paint" },
        { v: "🎵", c: "Activities", k: "music note" },
        { v: "🎧", c: "Activities", k: "headphones audio" },
        { v: "🎬", c: "Activities", k: "movie clapper" },
        { v: "⚽", c: "Activities", k: "soccer football" },
        { v: "🏀", c: "Activities", k: "basketball" },
        { v: "🏆", c: "Activities", k: "trophy win" },
        { v: "🎉", c: "Activities", k: "party confetti tada" },

        // Objects & Tech
        { v: "💻", c: "Objects", k: "laptop computer code dev" },
        { v: "🖥️", c: "Objects", k: "desktop monitor" },
        { v: "⌨️", c: "Objects", k: "keyboard" },
        { v: "📱", c: "Objects", k: "phone mobile" },
        { v: "📷", c: "Objects", k: "camera photo" },
        { v: "🔋", c: "Objects", k: "battery" },
        { v: "💡", c: "Objects", k: "bulb idea" },
        { v: "📚", c: "Objects", k: "books study" },
        { v: "📝", c: "Objects", k: "memo note write" },
        { v: "📌", c: "Objects", k: "pin" },
        { v: "🔒", c: "Objects", k: "lock security" },
        { v: "🔑", c: "Objects", k: "key" },
        { v: "🛠️", c: "Objects", k: "tools wrench hammer" },
        { v: "⚙️", c: "Objects", k: "gear settings" },
        { v: "📦", c: "Objects", k: "package box" },
        { v: "🐛", c: "Objects", k: "bug debug" },

        // Symbols & Hearts
        { v: "❤️", c: "Symbols", k: "red heart love" },
        { v: "🧡", c: "Symbols", k: "orange heart" },
        { v: "💛", c: "Symbols", k: "yellow heart" },
        { v: "💚", c: "Symbols", k: "green heart" },
        { v: "💙", c: "Symbols", k: "blue heart" },
        { v: "💜", c: "Symbols", k: "purple heart" },
        { v: "🖤", c: "Symbols", k: "black heart" },
        { v: "🤍", c: "Symbols", k: "white heart" },
        { v: "💔", c: "Symbols", k: "broken heart" },
        { v: "✨", c: "Symbols", k: "sparkles magic" },
        { v: "✅", c: "Symbols", k: "check done yes" },
        { v: "❌", c: "Symbols", k: "cross wrong no" },
        { v: "⚠️", c: "Symbols", k: "warning alert" },
        { v: "❗", c: "Symbols", k: "exclamation" },
        { v: "❓", c: "Symbols", k: "question" },
        { v: "💯", c: "Symbols", k: "100 percent" },
        { v: "➕", c: "Symbols", k: "plus add" },
        { v: "♾️", c: "Symbols", k: "infinity" }
    ]

    readonly property var kaomojiData: [
        // Happy
        { v: "(≧▽≦)", c: "Happy", k: "happy excited joy" },
        { v: "(◕‿◕)", c: "Happy", k: "happy cute smile" },
        { v: "(ﾉ◕ヮ◕)ﾉ*:･ﾟ✧", c: "Happy", k: "magic sparkles happy" },
        { v: "(*^▽^*)", c: "Happy", k: "joyful smile" },
        { v: "(o^▽^o)", c: "Happy", k: "happy" },
        { v: "(⌒‿⌒)", c: "Happy", k: "warm smile" },
        { v: "＼(＾▽＾)／", c: "Happy", k: "cheer hooray" },
        { v: "(☆▽☆)", c: "Happy", k: "starry excited" },
        { v: "(￣▽￣)", c: "Happy", k: "satisfied smug" },

        // Love
        { v: "(♡˙︶˙♡)", c: "Love", k: "love heart" },
        { v: "(づ￣ ³￣)づ", c: "Love", k: "hug kiss love" },
        { v: "(˘ ³˘)♥", c: "Love", k: "kiss heart" },
        { v: "(´∀｀)♡", c: "Love", k: "adore heart" },
        { v: "(♥ω♥*)", c: "Love", k: "heart eyes" },
        { v: "(つ≧▽≦)つ", c: "Love", k: "big hug" },
        { v: "(っ´ω`)ﾉ(╥ω╥)", c: "Love", k: "comfort pat" },

        // Sad
        { v: "(╥﹏╥)", c: "Sad", k: "cry sad" },
        { v: "(ಥ﹏ಥ)", c: "Sad", k: "tears sad" },
        { v: "(っ˘̩╭╮˘̩)っ", c: "Sad", k: "sad hug" },
        { v: "(｡•́︿•̀｡)", c: "Sad", k: "pout sad" },
        { v: "(；ω；)", c: "Sad", k: "cry" },
        { v: "(T_T)", c: "Sad", k: "crying" },
        { v: "(´；ω；`)", c: "Sad", k: "teary" },

        // Angry
        { v: "(╯°□°)╯︵ ┻━┻", c: "Angry", k: "table flip rage" },
        { v: "┬─┬ノ( º _ ºノ)", c: "Angry", k: "put table back" },
        { v: "(╬ಠ益ಠ)", c: "Angry", k: "angry furious" },
        { v: "(ง •̀_•́)ง", c: "Angry", k: "fight determined" },
        { v: "(｀皿´＃)", c: "Angry", k: "mad" },
        { v: "(눈_눈)", c: "Angry", k: "glare unimpressed" },

        // Shrug / Cool / Misc
        { v: "¯\\_(ツ)_/¯", c: "Shrug", k: "shrug idk whatever" },
        { v: "(⌐■_■)", c: "Shrug", k: "cool sunglasses" },
        { v: "(¬_¬ )", c: "Shrug", k: "side eye sus" },
        { v: "(⊙_⊙;)", c: "Shrug", k: "shocked nervous" },
        { v: "(・_・ヾ", c: "Shrug", k: "confused" },
        { v: "(͡° ͜ʖ ͡°)", c: "Shrug", k: "lenny smirk" },

        // Cute / Animals
        { v: "ʕ•ᴥ•ʔ", c: "Cute", k: "bear cute" },
        { v: "(=^･ω･^=)", c: "Cute", k: "cat kitty" },
        { v: "(づ｡◕‿‿◕｡)づ", c: "Cute", k: "cute hug" },
        { v: "૮ ˶ᵔ ᵕ ᵔ˶ ა", c: "Cute", k: "puppy cute" },
        { v: "(U・ᴥ・U)", c: "Cute", k: "dog" },
        { v: "／(=･ x ･=)＼", c: "Cute", k: "bunny rabbit" }
    ]

    readonly property var currentCategories: activeTab === "emojis" ? emojiCategories : kaomojiCategories

    readonly property var filteredItems: {
        var source = (activeTab === "emojis") ? emojiData : kaomojiData;
        var q = searchQuery.trim().toLowerCase();
        var cat = activeCategory;
        var out = [];
        for (var i = 0; i < source.length; i++) {
            var item = source[i];
            if (q.length > 0) {
                if (item.v.toLowerCase().indexOf(q) !== -1 || item.k.toLowerCase().indexOf(q) !== -1 || item.c.toLowerCase().indexOf(q) !== -1) {
                    out.push(item);
                }
            } else if (cat === "All" || item.c === cat) {
                out.push(item);
            }
        }
        return out;
    }

    function open() {
        searchQuery = "";
        searchInput.text = "";
        lastCopied = "";
        isOpen = true;
        focusTimer.restart();
    }

    function close() {
        isOpen = false;
    }

    function toggle() {
        if (isOpen) close();
        else open();
    }

    function copyValue(val) {
        if (!val) return;
        lastCopied = val;
        var b64 = Qt.btoa(unescape(encodeURIComponent(val)));
        Quickshell.execDetached([
            "sh", "-c",
            "printf '%s' '" + b64 + "' | base64 -d | wl-copy"
        ]);
        ClipboardTool.addEntry({ type: "text", value: val });
        copiedResetTimer.restart();
    }

    Timer {
        id: focusTimer
        interval: 40
        repeat: false
        onTriggered: {
            if (emojiTool.isOpen) searchInput.forceActiveFocus();
        }
    }

    Timer {
        id: copiedResetTimer
        interval: 2200
        repeat: false
        onTriggered: emojiTool.lastCopied = ""
    }

    PanelWindow {
        id: panelWindow

        visible: emojiTool.isOpen || card.opacity > 0.01
        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        color: "transparent"
        focusable: emojiTool.isOpen
        exclusiveZone: 0

        MouseArea {
            anchors.fill: parent
            enabled: emojiTool.isOpen
            onClicked: emojiTool.close()
        }

        Rectangle {
            id: card
            anchors.centerIn: parent
            width: 480
            height: 500
            radius: 12
            color: ThemeDaemon.bgBase
            border.color: ThemeDaemon.borderOuter
            border.width: 1

            opacity: emojiTool.isOpen ? 1.0 : 0.0
            scale: emojiTool.isOpen ? 1.0 : 0.96
            transformOrigin: Item.Center

            Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
            Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

            MouseArea { anchors.fill: parent }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 10

                // Top Bar: Title + Emojis / Kaomojis Mode Switcher
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Text {
                        text: "Emoji & Kaomoji"
                        color: ThemeDaemon.textPrimary
                        font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                        font.pixelSize: 13
                        font.weight: Font.Medium
                    }

                    Item { Layout.fillWidth: true }

                    Rectangle {
                        Layout.preferredHeight: 26
                        Layout.preferredWidth: modeRow.implicitWidth + 6
                        radius: 8
                        color: ThemeDaemon.bgPill

                        Row {
                            id: modeRow
                            anchors.centerIn: parent
                            spacing: 4

                            Repeater {
                                model: [
                                    { id: "emojis",   label: "Emojis" },
                                    { id: "kaomojis", label: "Kaomojis" }
                                ]

                                delegate: Rectangle {
                                    id: tabBtn
                                    required property var modelData
                                    readonly property bool active: emojiTool.activeTab === modelData.id

                                    width: tabTxt.implicitWidth + 14
                                    height: 20
                                    radius: 6
                                    color: active ? ThemeDaemon.accent : (tabMouse.containsMouse ? ThemeDaemon.bgHover : "transparent")
                                    Behavior on color { ColorAnimation { duration: 110 } }

                                    Text {
                                        id: tabTxt
                                        anchors.centerIn: parent
                                        text: tabBtn.modelData.label
                                        color: tabBtn.active ? ThemeDaemon.bgBase : ThemeDaemon.textSecondary
                                        font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                                        font.pixelSize: 10
                                        font.weight: Font.Medium
                                    }

                                    MouseArea {
                                        id: tabMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            emojiTool.activeTab = tabBtn.modelData.id;
                                            emojiTool.activeCategory = "All";
                                            grid.positionViewAtBeginning();
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // Search Bar at Top
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 36
                    radius: 8
                    color: ThemeDaemon.bgPill

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 8

                        Text {
                            text: "󰍉"
                            color: ThemeDaemon.accent
                            font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                            font.pixelSize: 14
                        }

                        Item {
                            Layout.fillWidth: true
                            Layout.fillHeight: true

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: emojiTool.activeTab === "emojis" ? "Search emojis..." : "Search kaomojis..."
                                color: ThemeDaemon.textSecondary
                                font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                                font.pixelSize: 12
                                visible: searchInput.text.length === 0
                            }

                            TextInput {
                                id: searchInput
                                anchors.fill: parent
                                verticalAlignment: TextInput.AlignVCenter
                                color: ThemeDaemon.textPrimary
                                selectionColor: ThemeDaemon.accent
                                selectedTextColor: ThemeDaemon.bgBase
                                font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                                font.pixelSize: 12
                                focus: emojiTool.isOpen

                                onTextChanged: {
                                    emojiTool.searchQuery = text;
                                    grid.positionViewAtBeginning();
                                }

                                Keys.onEscapePressed: emojiTool.close()
                            }
                        }
                    }
                }

                // Category Pills Row
                Flickable {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 26
                    contentWidth: catRow.implicitWidth
                    clip: true
                    flickableDirection: Flickable.HorizontalFlick

                    Row {
                        id: catRow
                        spacing: 5

                        Repeater {
                            model: emojiTool.currentCategories

                            delegate: Rectangle {
                                id: catPill
                                required property string modelData
                                readonly property bool isActive: emojiTool.activeCategory === modelData

                                width: catLbl.implicitWidth + 14
                                height: 24
                                radius: 6
                                color: isActive
                                    ? ThemeDaemon.bgHover
                                    : (catMouse.containsMouse ? ThemeDaemon.bgHoverSoft : ThemeDaemon.bgPill)
                                border.color: isActive ? ThemeDaemon.accent : "transparent"
                                border.width: 1
                                Behavior on color { ColorAnimation { duration: 100 } }

                                Text {
                                    id: catLbl
                                    anchors.centerIn: parent
                                    text: catPill.modelData
                                    color: catPill.isActive ? ThemeDaemon.accent : ThemeDaemon.textSecondary
                                    font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                                    font.pixelSize: 10
                                    font.weight: Font.Medium
                                }

                                MouseArea {
                                    id: catMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        emojiTool.activeCategory = catPill.modelData;
                                        grid.positionViewAtBeginning();
                                    }
                                }
                            }
                        }
                    }
                }

                // Emoji / Kaomoji Grid
                GridView {
                    id: grid
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true

                    readonly property bool isEmoji: emojiTool.activeTab === "emojis"
                    cellWidth: isEmoji ? Math.floor((width - 8) / 8) : Math.floor((width - 8) / 3)
                    cellHeight: isEmoji ? 46 : 40
                    model: emojiTool.filteredItems

                    ScrollBar.vertical: ScrollBar {
                        id: gridScroll
                        width: 4
                        policy: grid.contentHeight > grid.height ? ScrollBar.AsNeeded : ScrollBar.AlwaysOff
                        contentItem: Rectangle {
                            implicitWidth: 3
                            radius: 2
                            color: gridScroll.pressed ? ThemeDaemon.accent : ThemeDaemon.textMuted
                        }
                        background: Item {}
                    }

                    delegate: Item {
                        required property var modelData
                        width: grid.cellWidth
                        height: grid.cellHeight

                        Rectangle {
                            anchors.fill: parent
                            anchors.margins: 2
                            radius: 8
                            color: cellMouse.containsMouse ? ThemeDaemon.bgHover : ThemeDaemon.bgPill
                            scale: cellMouse.pressed ? 0.92 : (cellMouse.containsMouse ? 1.06 : 1.0)
                            Behavior on color { ColorAnimation { duration: 90 } }
                            Behavior on scale { NumberAnimation { duration: 110; easing.type: Easing.OutBack } }

                            Text {
                                anchors.centerIn: parent
                                width: parent.width - 6
                                horizontalAlignment: Text.AlignHCenter
                                text: modelData.v
                                color: ThemeDaemon.textPrimary
                                font.family: grid.isEmoji ? "sans-serif" : "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                                font.pixelSize: grid.isEmoji ? 22 : 11
                                elide: Text.ElideRight
                            }

                            MouseArea {
                                id: cellMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: emojiTool.copyValue(modelData.v)
                            }
                        }
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: emojiTool.filteredItems.length === 0
                        text: "No matches found"
                        color: ThemeDaemon.textSecondary
                        font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                        font.pixelSize: 12
                    }
                }

                // Copy Indicator Bar at Bottom
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 30
                    radius: 8
                    color: emojiTool.lastCopied.length > 0
                        ? Colors.withAlpha("33", Colors.rawGreen)
                        : ThemeDaemon.bgPill
                    border.color: emojiTool.lastCopied.length > 0
                        ? ThemeDaemon.accentGreen
                        : ThemeDaemon.borderSoft
                    border.width: 1
                    Behavior on color { ColorAnimation { duration: 140 } }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 6

                        Text {
                            text: emojiTool.lastCopied.length > 0
                                ? ("Copied  " + emojiTool.lastCopied + "  to clipboard!")
                                : ("Click any " + (emojiTool.activeTab === "emojis" ? "emoji" : "kaomoji") + " to copy • Esc to close")
                            color: emojiTool.lastCopied.length > 0 ? ThemeDaemon.accentGreen : ThemeDaemon.textSecondary
                            font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                            font.pixelSize: 11
                            font.weight: emojiTool.lastCopied.length > 0 ? Font.Medium : Font.Normal
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }

                        Text {
                            text: emojiTool.filteredItems.length + " items"
                            color: ThemeDaemon.textMuted
                            font.family: "JetBrainsMono Nerd Font, JetBrains Mono, sans-serif"
                            font.pixelSize: 10
                        }
                    }
                }
            }
        }
    }
}

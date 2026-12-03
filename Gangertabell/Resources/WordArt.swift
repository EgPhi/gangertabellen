import Foundation

/// Tillfällen då ordgrafik visas.
enum WordArtOccasion: Hashable {
    case start
    case levelUp
    case personalBest
}

/// En typografisk banner. Visas med monospace-typsnitt, så håll raderna lika långa
/// och använd ASCII eller box/blocktecken (─│╔═█▀▄). Undvik symboler som ♪ eller ♛:
/// de saknas i SF Mono och förskjuter raderna.
struct WordArt: Identifiable, Equatable {
    let id: String
    let title: String
    let occasions: Set<WordArtOccasion>
    let art: String

    var lines: [String] { art.components(separatedBy: "\n") }
    var width: Int { lines.map(\.count).max() ?? 0 }
}

/// Lägg till nya banners i `all`. Ange vid vilka tillfällen de får visas.
enum WordArtLibrary {
    static func random(for occasion: WordArtOccasion) -> WordArt {
        all.filter { $0.occasions.contains(occasion) }.randomElement() ?? all[0]
    }

    static func art(id: String?) -> WordArt? {
        guard let id else { return nil }
        return all.first { $0.id == id }
    }

    /// Ram med box-tecken runt en rubrik, t.ex. "NY NIVÅ".
    static func framed(_ text: String) -> String {
        let spaced = text.uppercased().map(String.init).joined(separator: " ")
        let inner = "   \(spaced)   "
        let bar = String(repeating: "═", count: inner.count)
        return "╔\(bar)╗\n║\(inner)║\n╚\(bar)╝"
    }

    static let all: [WordArt] = [
        // MARK: Stockholm
        WordArt(id: "stadshuset", title: "Stadshuset", occasions: [.start, .levelUp, .personalBest], art: #"""
                  w   w   w
                   \  |  /
                    \_|_/
                    |=+=|
                    |   |
                    | # |
                    | # |
         ___________| # |_______________
        | [] [] [] [] # [] [] [] [] [] |
        |_____________#_________________|
        ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
            ~  S T A D S H U S E T  ~
        """#),

        WordArt(id: "gamla-stan", title: "Gamla stan", occasions: [.start], art: #"""
                 +           |
                /|\         /^\        _|_
           _   / | \   _   |   |  __  |   |   _
          | |_/  |  \_| |__|   |_|  |_|   |__| |
          |  []  []  []  []  []  []  []  []    |
        ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
               G A M L A   S T A N
        """#),

        WordArt(id: "djurgardsfarjan", title: "Djurgårdsfärjan", occasions: [.start], art: #"""
                          |
                         _|_
                 _______|___|________
                 \  o   o   o   o   /
            ~~~~~~\________________/~~~~~~~~
            ~~ ~~~~ ~~~~~ ~~~~ ~~~~~ ~~~ ~~~
              D J U R G Å R D S F Ä R J A N
        """#),

        WordArt(id: "vasterbron", title: "Västerbron", occasions: [.start], art: #"""
         _____________________________________________
          \__/   \__/   \___/       \___/   \__/   \__/
           ||     ||      \\         //      ||     ||
        ~~~||~~~~~||~~~~~~~\\~~~~~~~//~~~~~~~||~~~~~||~~~
                    V Ä S T E R B R O N
        """#),

        WordArt(id: "riddarfjarden", title: "Riddarfjärden", occasions: [.start, .personalBest], art: #"""
           _/\_    __/\__       _||_     /\
          |    |__|      |_____|    |___/  \___
        ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
         ~    ~~    ~     ~~~     ~    ~~    ~    ~
             R I D D A R F J Ä R D E N
        """#),

        // MARK: Sverige
        WordArt(id: "dalahast", title: "Dalahäst", occasions: [.start], art: #"""
                   __
                  /  \__
             ____/   ___)
            /  * * *  |
           |  ~~~~~~  |
           |__|____|__|
            |_|    |_|
           D A L A H Ä S T
        """#),

        WordArt(id: "midsommar", title: "Midsommarstång", occasions: [.start], art: #"""
                  (O)
            (O)----+----(O)
             |     |     |
                   |
            \   \  |  /   /
         ~~~~~~~~~~|~~~~~~~~~~
           M I D S O M M A R
        """#),

        WordArt(id: "fjall", title: "Fjäll", occasions: [.start, .levelUp], art: #"""
                    /\
                   /**\         /\
             /\   /    \       /  \    /\
            /  \ /      \     /    \  /  \
           /    \        \   /      \/    \
          /      \        \ /        \     \
           F J Ä L L E T   K A L L A R
        """#),

        WordArt(id: "granskog", title: "Granskog", occasions: [.start], art: #"""
             /\       /\      /\        /\
            /  \     /  \    /  \      /  \
           /    \   /    \  /    \    /    \
          /      \ /      \/      \  /      \
             ||       ||      ||        ||
             G R A N S K O G E N
        """#),

        WordArt(id: "lagereld", title: "Lägereld", occasions: [.start, .personalBest], art: #"""
                   )   (
                  (  )  )
                   ) ( (
                 _(_)_)_)_
                /\/\/\/\/\/\
           A L L T I D   R E D O
        """#),

        // MARK: Körmusik
        WordArt(id: "g-klav", title: "G-klav", occasions: [.levelUp, .personalBest], art: #"""
              _
             / \
        ====|==/=====================================
            | /        o
        ===/|=================|=========o===========
          / |  \         |    |         |
        =|==(_)=|========|====O=========|===========
          \ |  /         O
        ===`|=========================================
           _|
          (_/          G - K L A V
        """#),

        WordArt(id: "f-klav", title: "F-klav", occasions: [.personalBest], art: #"""
        =============================================
           ___   .
        ==/   \====|=================|==============
               )  .|        O        |
        ======/====O=========|=======O==============
           __/               |
        =============================================
                  F - K L A V   ( B A S )
        """#),

        WordArt(id: "dirigentpinne", title: "Dirigentpinne", occasions: [.levelUp, .personalBest], art: #"""
                                     *
                                   /
                                 /
                               /
                      ________/
                     (________)
           ---  takt ett  ---  takt två  ---
                 D I R I G E N T E N
        """#),

        WordArt(id: "korpodium", title: "Körpodium", occasions: [.start, .levelUp], art: #"""
                o   o   o   o   o   o
               /|\ /|\ /|\ /|\ /|\ /|\
            o   o   o   o   o   o   o   o
           /|\ /|\ /|\ /|\ /|\ /|\ /|\ /|\
          _________________________________
         |   S    |   A    |   T    |   B   |
         |________|________|________|_______|
                 K Ö R P O D I E T
        """#),

        WordArt(id: "orgelpipor", title: "Orgelpipor", occasions: [.levelUp], art: #"""
                       ||
                    || || ||
                 || || || || ||
              || || || || || || ||
              || || || || || || ||
              []=[]=[]=[]=[]=[]=[]
              |__________________|
                  O R G E L N
        """#),

        // MARK: Dykning och pyramider
        WordArt(id: "dykhjalm", title: "Dykhjälm", occasions: [.start, .personalBest], art: #"""
                    o  O
                      o
                  _________  O
                /  _______  \
               |  /       \  |  o
             -=| |  ( _ )  | |=-
               |  \_______/  |
                \___________/
                 |=========|
               D Y K H J Ä L M E N
        """#),

        WordArt(id: "bubblor", title: "Bubblor", occasions: [.start], art: #"""
             o        O         o
                O         o
           o         .        O      o
              .   O      o   .
           ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
             B U B B L O R   U P P Å T
        """#),

        WordArt(id: "giza", title: "Giza", occasions: [.start, .levelUp, .personalBest], art: #"""
                            /\
                           /  \            /\
               /\         /    \          /  \
              /  \       /      \        /    \
             /    \     /        \      /      \
          __/______\___/__________\____/________\__
          :::::::::::::::::::::::::::::::::::::::::::
                  G I Z A P L A T Å N
        """#),
    ]
}

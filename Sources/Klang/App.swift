import SwiftUI
import AVFoundation
@main struct Prisma:App {
    @StateObject var m=Model()
    var body:some Scene {
        Window("Prisma",id:"main"){
            Content(m:m).preferredColorScheme(.dark)
        }.windowStyle(.hiddenTitleBar).defaultSize(width:1380,height:910)
        .commands {
            CommandMenu("Wiedergabe"){
                Button("Wiedergabe / Pause",action:m.toggle).keyboardShortcut(.space,modifiers:[])
                Button("Nächster Titel"){m.next()}.keyboardShortcut(.rightArrow,modifiers:.command)
                Button("Vorheriger Titel"){m.next(-1)}.keyboardShortcut(.leftArrow,modifiers:.command)
                Button("Bühne umschalten"){m.immersive.toggle()}.keyboardShortcut("i")
                Button("Musikordner öffnen"){NSWorkspace.shared.open(musicRoot)}
                Button("Neue Titel einlesen"){m.reload(true)}.disabled(m.loading)
            }
        }
    }
}
struct Results:View {
    @ObservedObject var m:Model
    let tint:Color
    @State var list=[Song]()
    var body:some View {
        VStack {
            HStack {
                Text(m.favoritesOnly ? "Favoriten":"Suchergebnisse").font(.title2.bold())
                Text("\(list.count)").foregroundStyle(.secondary)
                Spacer()
                Button("Zurück zu den Alben"){m.favoritesOnly=false;m.query=""}.buttonStyle(.plain).foregroundStyle(tint)
            }
            if list.isEmpty {ContentUnavailableView(m.favoritesOnly ? "Noch keine passenden Favoriten":"Keine Treffer",systemImage:m.favoritesOnly ? "heart":"magnifyingglass")}
            ScrollView {
                LazyVStack(spacing:4) {
                    ForEach(list){s in
                        HStack{
                            Button{
                                m.focus(s);m.play(s,in:list);m.immersive=false;m.query="";m.favoritesOnly=false
                            } label:{
                                HStack(spacing:14){
                                    Cover(song:s).frame(width:38,height:38).clipShape(RoundedRectangle(cornerRadius:5))
                                    Text(s.title).fontWeight(.semibold).frame(maxWidth:.infinity,alignment:.leading)
                                    Text(s.artist).frame(maxWidth:.infinity,alignment:.leading)
                                    Text(s.album).foregroundStyle(.secondary).frame(maxWidth:.infinity,alignment:.leading)
                                    Text(clock(s.duration)).monospacedDigit()
                                }.contentShape(Rectangle()).lineLimit(1)
                            }.buttonStyle(.plain)
                            Glyph(m.favorites.contains(s.id) ? "heart.fill":"heart","Favorit umschalten"){m.star(s)}.foregroundStyle(tint)
                        }.padding(.horizontal,10).padding(.vertical,4).background(.white.opacity(0.04),in:RoundedRectangle(cornerRadius:9))
                    }
                }
            }
        }.task(id:m.query+"\(m.favoritesOnly)-\(m.favorites.count)-\(m.songs.count)"){
            let q=m.query,stars=m.favorites,fav=m.favoritesOnly,songs=m.songs
            let matches=await Task.detached {songs.filter{(!fav || stars.contains($0.id)) && (q.isEmpty || $0.search.localizedStandardContains(q))}}.value
            if !Task.isCancelled {list=matches}
        }
    }
}
struct Content:View {
    @ObservedObject var m:Model
    @FocusState var searching:Bool
    var theme:Theme {Theme(m.genre)}
    var header:some View {
        HStack(spacing:12){
            HStack(spacing:3) {
                ForEach(0..<6){i in Capsule().fill(LinearGradient(colors:[theme.light,theme.mid,theme.deep],startPoint:.top,endPoint:.bottom)).frame(width:4,height:[13,23,31,19,26,12][i]).rotationEffect(.degrees(18))}
            }
            Text("PRISMA").font(.system(size:19,weight:.heavy)).tracking(3.2)
            Spacer()
            HStack {
                Image(systemName:"magnifyingglass")
                TextField("Interpret, Album oder Titel",text:$m.query).textFieldStyle(.plain).focused($searching).onChange(of:m.query){_,q in if !q.isEmpty {m.immersive=false}}
                if m.query.isEmpty {Text("⌘ F").font(.caption)} else {Glyph("xmark.circle.fill","Suche leeren",12){m.query="";searching=false}}
            }.foregroundStyle(Color.secondaryWhite).padding(.horizontal,13).frame(width:315,height:35).background(.white.opacity(0.065),in:Capsule()).overlay(Capsule().stroke(.white.opacity(0.08)))
            Spacer()
            if m.loading {ProgressView().controlSize(.small)}else{Text("\(m.songs.count.formatted(.number.locale(Locale(identifier:"de_DE")))) Titel").foregroundStyle(Color.secondaryWhite).font(.system(size:12))}
            Glyph("dice","Zufallsfund abspielen",17){if let s=m.songs.randomElement(){m.focus(s);m.play(s,in:m.album?.songs);m.query="";m.favoritesOnly=false}}
            Glyph(m.favoritesOnly ? "heart.fill":"heart","Favoriten",17){m.favoritesOnly.toggle();m.immersive=false}.foregroundStyle(m.favoritesOnly ? theme.light:.white)
            Menu {
                Button("Neue Titel einlesen"){m.reload(true)}.disabled(m.loading)
                Button("Im Finder zeigen"){if let s=m.current {NSWorkspace.shared.activateFileViewerSelecting([s.url])}}
                Button("Zum laufenden Album"){if let s=m.current {m.focus(s);m.query="";m.favoritesOnly=false;m.immersive=false}}
            }label:{Image(systemName:"ellipsis.circle").font(.system(size:17))}.menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize()
        }.frame(height:54)
    }
    var body:some View {
        GeometryReader {geo in
            VStack(spacing:0){
                header
                if let s=m.current {
                    HStack(spacing:14){
                        Poster(m:m,s:s,theme:theme).frame(width:m.immersive ? geo.size.width-60:(geo.size.width-60)*0.37)
                        if !m.immersive {
                            if !m.query.isEmpty || m.favoritesOnly {Results(m:m,tint:theme.light).padding(18)}
                            else {Browse(m:m,tint:theme.light)}
                        }
                    }.padding(.top,9)
                    Transport(m:m,tint:theme.light).background(.white.opacity(0.055),in:RoundedRectangle(cornerRadius:19)).padding(.top,14)
                } else if m.loading {Spacer();ProgressView("Mediathek wird geladen …");Spacer()}
                else {ContentUnavailableView("Keine Musik gefunden",systemImage:"music.note",description:Text(musicRoot.path))}
            }.padding(.horizontal,30).padding(.bottom,22).padding(.top,5)
        }.frame(minWidth:1050,minHeight:760).background(RadialGradient(colors:[theme.deep.opacity(0.16),.clear],center:.leading,startRadius:20,endRadius:950).background(Color(0x101014)).ignoresSafeArea()).tint(theme.light)
        .background(Button(""){searching=true}.keyboardShortcut("f").hidden())
        .onExitCommand{searching=false;m.query="";m.favoritesOnly=false;m.immersive=false;m.tracksOpen=false}
        .alert("Prisma",isPresented:Binding(get:{!m.error.isEmpty},set:{_ in m.error=""})){Button("OK"){m.error=""}}message:{Text(m.error)}
    }
}

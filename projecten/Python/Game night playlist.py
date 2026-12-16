playlist = ["Sunrise", "Ocean", "Sunrise", "Sky"]
new_songs = ["Night", "Forest"]
print(playlist[0])
print(playlist[-1])
print(len(playlist)) 
playlist.append("Moon")
print(playlist)
playlist.extend(new_songs)
print(playlist)
playlist.insert(0,'Intro')
print(playlist)
playlist.remove("Sunrise")
print(playlist)
playlist.pop(4)
print(playlist)
print(playlist.count("Sunrise"))
print(playlist.index("Ocean"))
print(playlist)
backup = playlist.copy()
print(backup)
playlist.sort()
print(playlist)
playlist.reverse()
print(playlist)
print(backup)
temporary=playlist.copy()
print(temporary)
print(playlist)
Song=input("choose a Song please").Strip()
if Song in playlist:
    print( "Song found")
else:
    print( "Song not found")







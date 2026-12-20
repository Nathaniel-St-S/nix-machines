_: {
  local.modules.acls.system =
    { config, ... }:
    let
      username = config.my.username;
    in
    {
      users.groups.admins = { };

      systemd.tmpfiles.rules = [

        "d /srv/server-config 0775 ${username} admins -"
        "d /srv/media/pictures 0755 root root -"
        "d /srv/media/videos 0755 root root -"
        "d /srv/media 0755 root root -"
        "d /srv/media/shows 0755 root root -"
        "d /srv/media/anime 0755 root root -"
        "d /srv/media/movies 0755 root root -"
        "d /srv/media/music 0755 root root -"
        "d /srv/media/podcasts 0755 root root -"
        "d /srv/media/audiobooks 0755 root root -"
        "d /srv/media/books 0755 1000 1000 -"
        "d /srv/media/comics 0755 1000 1000 -"
        "d /srv/media/manga 0755 1000 1000 -"

        "a+ /srv/server-config - - - - group:admins:rwx"
        "A+ /srv/server-config - - - - group:admins:rwx"

        "a+ /srv/media - - - - group:admins:rwx"
        "a+ /srv/media/shows - - - - group:admins:rwx"
        "a+ /srv/media/anime - - - - group:admins:rwx"
        "a+ /srv/media/movies - - - - group:admins:rwx"
        "a+ /srv/media/music - - - - user:${username}:rwx"

        "a+ /srv/media/pictures - - - - group:admins:rwx"
        "a+ /srv/media/videos - - - - group:admins:rwx"

        "a+ /srv/media - - - - mask::rwx"
        "a+ /srv/media/shows - - - - mask::rwx"
        "a+ /srv/media/anime - - - - mask::rwx"
        "a+ /srv/media/movies - - - - mask::rwx"

        "a+ /srv/media/pictures - - - - mask::rwx"
        "a+ /srv/media/videos - - - - mask::rwx"

        "a+ /srv/media/books - - - - group:admins:rwx"
        "a+ /srv/media/books - - - - mask::rwx"

        "a+ /srv/media/comics - - - - group:admins:rwx"
        "a+ /srv/media/comics - - - - mask::rwx"

        "a+ /srv/media/manga - - - - group:admins:rwx"
        "a+ /srv/media/manga - - - - mask::rwx"

        "A+ /srv/media - - - - group:admins:rwx"
        "A+ /srv/media - - - - mask::rwx"

        "A+ /srv/media/pictures - - - - group:admins:rwx"
        "A+ /srv/media/pictures - - - - mask::rwx"
        "A+ /srv/media/videos - - - - group:admins:rwx"
        "A+ /srv/media/videos - - - - mask::rwx"

        "A+ /srv/media/movies - - - - group:admins:rwx"
        "A+ /srv/media/movies - - - - mask::rwx"

        "A+ /srv/media/shows - - - - group:admins:rwx"
        "A+ /srv/media/shows - - - - mask::rwx"

        "A+ /srv/media/anime - - - - group:admins:rwx"
        "A+ /srv/media/anime - - - - mask::rwx"

        "A+ /srv/media/music - - - - group:admins:rwx"
        "A+ /srv/media/music - - - - user:${username}:rwx"
        "A+ /srv/media/music - - - - mask::rwx"

        "A+ /srv/media/books - - - - group:admins:rwx"
        "A+ /srv/media/books - - - - mask::rwx"

        "A+ /srv/media/comics - - - - group:admins:rwx"
        "A+ /srv/media/comics - - - - mask::rwx"

        "A+ /srv/media/manga - - - - group:admins:rwx"
        "A+ /srv/media/manga - - - - mask::rwx"
      ];
    };
}

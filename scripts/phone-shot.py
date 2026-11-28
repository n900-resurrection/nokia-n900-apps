# -*- coding: utf-8 -*-
# Run ON THE PHONE (python2.5 + PyGTK, DISPLAY=:0, as the user): save a screenshot of the whole screen: phone-shot.py out.png
import sys
import gtk
w = gtk.gdk.get_default_root_window()
sz = w.get_size()
pb = gtk.gdk.Pixbuf(gtk.gdk.COLORSPACE_RGB, False, 8, sz[0], sz[1])
pb = pb.get_from_drawable(w, w.get_colormap(), 0, 0, 0, 0, sz[0], sz[1])
pb.save(sys.argv[1], "png")

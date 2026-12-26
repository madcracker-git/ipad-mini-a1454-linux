/* A small C program with a window (GTK 3).
 * Build on the iPad:  gcc hello.c -o hello-c $(pkg-config --cflags --libs gtk+-3.0) */
#include <gtk/gtk.h>

static void tap(GtkButton *b, gpointer n)
{
    char t[64];
    g_snprintf(t, sizeof t, "Tapped %d times", ++*(int *)n);
    gtk_button_set_label(b, t);
}

int main(int argc, char **argv)
{
    static int count;
    gtk_init(&argc, &argv);
    GtkWidget *w = gtk_window_new(GTK_WINDOW_TOPLEVEL), *b = gtk_button_new_with_label("Built in C on the iPad. Tap me");
    gtk_window_set_title(GTK_WINDOW(w), "C app");
    gtk_window_set_default_size(GTK_WINDOW(w), 500, 200);
    gtk_container_add(GTK_CONTAINER(w), b);
    g_signal_connect(b, "clicked", G_CALLBACK(tap), &count);
    g_signal_connect(w, "destroy", G_CALLBACK(gtk_main_quit), NULL);
    gtk_widget_show_all(w);
    gtk_main();
    return 0;
}

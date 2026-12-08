# %% [md]
# ---
#
# ## Las tres redes en VOSviewer
#
# **Qué vamos a hacer.** Guardar las tres redes de la práctica 5 (coautoría, acoplamiento y co-citación) en archivos que VOSviewer Online puede abrir. Ejecuta antes **toda** la práctica 5: estas celdas usan sus tres redes (`A`, `B`, `K`) y sus comunidades. Si Colab se reinició, vuelve a ejecutarla desde su primera celda.
#
# Las posiciones son las mismas de los dibujos de la práctica 5 (misma semilla), y los colores son las comunidades de Louvain.
#
# **Cómo abrir tu archivo.** En Colab, abre el panel de archivos (icono de carpeta), descarga el `.json` de la carpeta `salidas_r`, entra a [app.vosviewer.com](https://app.vosviewer.com), usa el botón **Open** y elige tu archivo.
#
# **Qué deberías ver.** Una línea `Guardado para VOSviewer: ...` en cada celda.
# %% [md]
# ### Coautoría
#
# **Antes:** ejecuta la celda de **Coautoría** de la práctica 5 (crea `A`).
#
# Cada punto es un nombre; el tamaño depende de cuántos documentos firma. Mapa del curso ya preparado: [coautoría](https://app.vosviewer.com/?json=https://raw.githubusercontent.com/iortiz1891/mineria-literatura-taller/main/vosviewer/coautoria.json).
# %%
# Guarda la red de coautoría (A) con las posiciones del dibujo de la práctica 5.
set.seed(3); a_vosviewer(A, layout_with_fr(A), V(A)$name, com_a, as.numeric(n_doc[V(A)$name]) * 4, "Tamaño", "vos_coautoria")
# %% [md]
# ### Acoplamiento bibliográfico
#
# **Antes:** ejecuta la celda de **Acoplamiento bibliográfico** de la práctica 5 (crea `B`). Si ves `object 'B' not found`, es que no se ejecutó.
#
# Cada punto es un documento incluido, con la última palabra del nombre de quien firma primero y el año. Mapa del curso ya preparado: [acoplamiento](https://app.vosviewer.com/?json=https://raw.githubusercontent.com/iortiz1891/mineria-literatura-taller/main/vosviewer/acoplamiento.json).
# %%
# Guarda la red de acoplamiento (B) con las posiciones del dibujo de la práctica 5.
set.seed(3); a_vosviewer(B, layout_with_fr(B), paste(ap, inc$anio[m]), com_b, strength(B) * 8, "Tamaño", "vos_acoplamiento")
# %% [md]
# ### Co-citación
#
# **Antes:** ejecuta la celda de **Co-citación** de la práctica 5 (crea `K`). Si ves `object 'K' not found`, es que no se ejecutó.
#
# Cada punto es una obra citada, con su autor y año. Mapa del curso ya preparado: [co-citación](https://app.vosviewer.com/?json=https://raw.githubusercontent.com/iortiz1891/mineria-literatura-taller/main/vosviewer/cocitacion.json).
# %%
# Guarda la red de co-citación (K) con las posiciones del dibujo de la práctica 5.
set.seed(3); a_vosviewer(K, layout_with_fr(K), corto, com_k, as.numeric(veces[V(K)$name]) * 4, "Tamaño", "vos_cocitacion")

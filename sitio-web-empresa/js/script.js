// Formulario de contacto: validación sencilla y mensaje de confirmación
document.addEventListener("DOMContentLoaded", function () {
    var form = document.getElementById("formContacto");
    if (!form) return;

    form.addEventListener("submit", function (e) {
        e.preventDefault();
        var salida = document.getElementById("respuestaForm");
        var nombre = document.getElementById("nombre").value.trim();
        var correo = document.getElementById("correo").value.trim();
        var mensaje = document.getElementById("mensaje").value.trim();
        var mayor = document.getElementById("mayor").checked;

        if (!nombre || !correo || !mensaje) {
            salida.className = "mt-3 alert alert-warning";
            salida.textContent = "Por favor completa todos los campos.";
            return;
        }
        if (!mayor) {
            salida.className = "mt-3 alert alert-warning";
            salida.textContent = "Debes ser mayor de 18 años para realizar pedidos de licor.";
            return;
        }

        salida.className = "mt-3 alert alert-success";
        salida.textContent = "¡Gracias, " + nombre + "! Recibimos tu mensaje y te responderemos pronto.";
        form.reset();
    });
});

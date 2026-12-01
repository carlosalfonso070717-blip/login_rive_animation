import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:rive/rive.dart';
import 'dart:async'; //3.1 Importar el timer
//5.1 Importar Firebase Auth y la pantalla de productos
import 'package:firebase_auth/firebase_auth.dart';
import 'products_screen.dart';
// B. Pantalla de registro
import 'signup_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  /// Controla si la contraseña se muestra u oculta
  bool _isObscure = true;

  //1.1 Máquina estado de la animación
  StateMachineController? _controller;

  //StateMachineInput
  SMIBool? _isChecking;
  SMIBool? _isHandsUp;
  SMITrigger? _trigSuccess;
  SMITrigger? _trigFail;
  SMINumber? _numLook;

  // Timer para detener el recorrido de la mirada después de 3 segundos
  Timer? typingDebounce;
  

  //Crear variables para FocusNode (Examen: que es un FocusNode (para que un campo de texto esté resaltado) y el ciclo de vida de un widget)
  final _emailFocusNode = FocusNode();
  final _passwordFocusNode = FocusNode();

  //4.1 Controles para manipular lo que escribe el usuario
  final emailCtrl = TextEditingController();
  final passCtrl = TextEditingController();

  //5.2 Variable para mostrar el CircularProgressIndicator mientras carga
  bool _isLoading = false;

  // A. Mensaje global único (OWASP: no revelar si falló el correo o la contraseña)
  static const String _msgInvalid = 'Invalid credentials';

  void _showGlobalError() {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text(_msgInvalid),
          backgroundColor: Colors.red,
        ),
      );
  }

  // 4.4 Acción del botón de login
  //5.3 Convertir _onLogin en asíncrono (Future<void> ... async)
  Future<void> _onLogin() async {
    //Recortar espacios en blanco accidentales
    final email = emailCtrl.text.trim();
    final pass = passCtrl.text;

    //4.6 Cerrar el teclado y oso neutro
    FocusScope.of(context).unfocus();
    typingDebounce?.cancel();
    _isChecking?.change(false);
    _isHandsUp?.change(false);
    _numLook?.value = 50.0;

    //4.9 Solo se valida que los campos no estén vacíos (sin Regex ni error por campo)
    if (email.isEmpty || pass.isEmpty) {
      _trigFail?.fire();
      _showGlobalError();
      return;
    }

    //5.4 Activar el CircularProgressIndicator
    setState(() {
      _isLoading = true;
    });

    try {
      //5.5 Autenticar usuario en Firebase (esperamos un par de segundos para ver el loading)
      await Future.delayed(const Duration(seconds: 2));
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: pass,
      );

      //5.6 Disparar éxito del osito y esperar a que termine su animación
      // (el loader sigue girando hasta navegar, el botón no vuelve a decir "Login")
      _trigSuccess?.fire();
      await Future.delayed(const Duration(seconds: 2));

      //5.7 Navegar a la pantalla de productos de Spring Boot
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const ProductsScreen()),
      );
    } catch (e) {
      // Ver en consola el motivo real (solo para depurar)
      debugPrint('Microsoft sign-in error: ${e is FirebaseAuthException ? '${e.code} | ${e.message}' : e}');
      //5.8 Si Firebase rechaza el login, apagar loading, osito triste y mensaje global
      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });
      _trigFail?.fire();
      _showGlobalError();
    }
  }

  // Hito 2 C. Inicio de sesión con Google (proveedor habilitado en Firebase)
  Future<void> _onGoogleSignIn() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _isLoading = true;
    });

    try {
      final provider = GoogleAuthProvider();
      if (kIsWeb) {
        await FirebaseAuth.instance.signInWithPopup(provider);
      } else {
        // Android / iOS: abre la pantalla de Google y regresa a la app
        await FirebaseAuth.instance.signInWithProvider(provider);
      }

      // Igual que el login normal: osito celebra y navegar (el loader sigue girando)
      if (!mounted) return;
      _trigSuccess?.fire();
      await Future.delayed(const Duration(seconds: 2));

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const ProductsScreen()),
      );
    } catch (e) {
      debugPrint('Google sign-in error: ${e is FirebaseAuthException ? e.code : e}');
      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });
      _trigFail?.fire();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Google sign-in was cancelled or failed')),
        );
    }
  }

  // Inicio de sesión con Microsoft (proveedor habilitado en Firebase)
  Future<void> _onMicrosoftSignIn() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _isLoading = true;
    });

    try {
      final provider = MicrosoftAuthProvider();
      if (kIsWeb) {
        await FirebaseAuth.instance.signInWithPopup(provider);
      } else {
        await FirebaseAuth.instance.signInWithProvider(provider);
      }

      if (!mounted) return;
      _trigSuccess?.fire();
      await Future.delayed(const Duration(seconds: 2));

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const ProductsScreen()),
      );
    } catch (e) {
      debugPrint('Microsoft sign-in error: ${e is FirebaseAuthException ? e.code : e}');
      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });
      _trigFail?.fire();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Microsoft sign-in was cancelled or failed')),
        );
    }
  }

  // C. Recuperar contraseña: pide el correo y envía el enlace real con Firebase
  Future<void> _showResetDialog() async {
    final resetCtrl = TextEditingController(text: emailCtrl.text.trim());
    final messenger = ScaffoldMessenger.of(context);

    final email = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset password'),
        content: TextField(
          controller: resetCtrl,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(hintText: 'Email'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, resetCtrl.text.trim()),
            child: const Text('Send'),
          ),
        ],
      ),
    );
    resetCtrl.dispose();

    if (email == null || email.isEmpty) return;

    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
    } catch (e) {
      debugPrint('Reset error: ${e is FirebaseAuthException ? e.code : e}');
    }
    // Mensaje genérico: no revela si el correo existe (OWASP)
    messenger.showSnackBar(
      const SnackBar(
        content: Text('If the email is registered, you will receive a link to reset your password.'),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
  
    // Agregar listeners a los FocusNode
    _emailFocusNode.addListener(() {
      if (_emailFocusNode.hasFocus) {
        // El campo de email tiene el foco
        if (_isHandsUp != null) {
          _isHandsUp!.change(false);

          //Mirada neutral
          _numLook?.value = 50.0;
        }
        if (_isChecking != null) {
          _isChecking!.change(true);
        }
      } else {
        // El campo de email perdió el foco
        if (_isChecking != null) {
          _isChecking!.change(false);
        }
      }
    });

    _passwordFocusNode.addListener(() {
      _isHandsUp?.change(_passwordFocusNode.hasFocus);
    });
  }




  /// Controladores para leer el texto de los campos
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    /// Obtiene el tamaño de la pantalla del dispositivo
    final Size screenSize = MediaQuery.of(context).size;

    return Scaffold(
      body: SingleChildScrollView(
        child: SafeArea(
          // Permite hacer scroll cuando aparece el teclado (evita overflow)
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 10.0),
            child: Column(
              children: [
                SizedBox(
                  width: screenSize.width,
                  height: 200,
                  child: RiveAnimation.asset(
                    'assets/carlos.riv',
                    stateMachines: ['Login Machine'],
                    //1.2 vincular la animación con la máquina de estado
                    onInit: (artboard){
                      _controller = StateMachineController.fromArtboard(
                        artboard, 
                        'Login Machine'
                      );

                      //1.3 Verificar que inició bien
                      if(_controller == null) return;
                      //Agregar el controlador al artboard
                      artboard.addController(_controller!);
                      //Vincular las variables
                      _isChecking = _controller!.findSMI('isChecking');
                      _isHandsUp = _controller!.findSMI('isHandsUp');
                      _trigSuccess = _controller!.findSMI('trigSuccess');
                      _trigFail = _controller!.findSMI('trigFail');
                      _numLook = _controller!.findSMI('numLook');
                    },


                    fit: BoxFit.contain,
                  ),
                ),
                const SizedBox(height: 10),
        
                // Email
                TextField(
                  controller: emailCtrl,
                  //Agregar el FocusNode al TextField
                  focusNode: _emailFocusNode,
                  onChanged: (value){
                    if(_isHandsUp != null){
                      // No tapes los ojos al ver el email
                      //_isHandsUp!.change(false);
                    }
                    // Si isHandsUp es nulo, no hacemos nada
                    if(_isChecking == null) return;
                    //Activa el modo chismoso
                    _isChecking!.change(true);

                    //Implementar recorrido de mirada
                    //Ajuste de límites del 0 al 100
                    //80 medida de calibración. Clamp es una función que limita un valor a un rango específico
                    final look = (value.length / 80.0 * 100.0).clamp(0.0, 100.0);

                    _numLook?.value = look;

                    //Debounce: si vuelve a teclear antes de 3 segundos, reinicia el timer
                    typingDebounce?.cancel();

                    //Crear nuevo timer
                    typingDebounce = Timer(const Duration(seconds: 3), () {
                      if(!mounted) return;

                      // Mirada neutra
                      _isChecking?.change(false);

                    });
                  },
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    hintText: 'Email',
                    prefixIcon: const Icon(Icons.email),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12.0),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
        
                // Contraseña
                TextField(
                  controller: passCtrl,
                  //Agregar el FocusNode al TextField
                  focusNode: _passwordFocusNode,
                  onChanged: (value){
                    if(_isChecking != null){
                      // No actives el modo chismoso mientras escribes la contraseña
                      //_isChecking!.change(false);
                    }
                    if(_isHandsUp == null) return;
                    //Tapa los ojos
                    _isHandsUp!.change(true);
                  },
                  obscureText: _isObscure,
                  textInputAction: TextInputAction.done,
                  decoration: InputDecoration(
                    hintText: 'Password',
                    prefixIcon: const Icon(Icons.lock),
                    suffixIcon: IconButton(
                      onPressed: () {
                        setState(() {
                          _isObscure = !_isObscure;
                        });
                      },
        
                      icon: Icon(
                        _isObscure ? Icons.visibility : Icons.visibility_off,
                      ),
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12.0),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: screenSize.width,
                  // C. "Forgot Password?" abre el diálogo de recuperación
                  child: GestureDetector(
                    onTap: _showResetDialog,
                    child: const Text(
                      "Forgot Password?",
                      textAlign: TextAlign.right,
                      style: TextStyle(decoration: TextDecoration.underline),
                    ),
                  ),
                ),

                const SizedBox(height: 10),
                MaterialButton(
                  minWidth: screenSize.width,
                  height: 50,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12.0),
                  ),
                  onPressed: _isLoading ? null : _onLogin,
                  color: Colors.blue,
                  textColor: Colors.white,
                  // Mientras carga, el botón se queda azul (no se pone gris)
                  disabledColor: Colors.blue,
                  disabledTextColor: Colors.white,
                  child: _isLoading
                      ? const SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Login'),
                ),

                const SizedBox(height: 12),
                // Hito 2 C. Botón "Continue with Google"
                SizedBox(
                  width: screenSize.width,
                  height: 50,
                  child: OutlinedButton.icon(
                    onPressed: _isLoading ? null : _onGoogleSignIn,
                    style: OutlinedButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12.0),
                      ),
                    ),
                    icon: const Text(
                      'G',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.red,
                      ),
                    ),
                    label: const Text('Continue with Google'),
                  ),
                ),

                const SizedBox(height: 12),
                // Botón "Continue with Microsoft"
                SizedBox(
                  width: screenSize.width,
                  height: 50,
                  child: OutlinedButton.icon(
                    onPressed: _isLoading ? null : _onMicrosoftSignIn,
                    style: OutlinedButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12.0),
                      ),
                    ),
                    icon: const Icon(Icons.window, color: Colors.blue),
                    label: const Text('Continue with Microsoft'),
                  ),
                ),

                const SizedBox(height: 20),
                SizedBox(
                  width: screenSize.width,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text("Don't have an account?"),
                      const SizedBox(width: 5),
                      // B. "Sign Up" navega al registro con Navigator.push (se puede regresar)
                      GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const SignUpScreen(),
                            ),
                          );
                        },
                        child: const Text(
                          "Sign Up",
                          style: TextStyle(
                            decoration: TextDecoration.underline,
                            fontWeight: FontWeight.bold,
                            color: Colors.black,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

            ),
          ),
        ),
      ),
    );
  } 
  @override
  void dispose(){
    _emailController.dispose();
    _passwordController.dispose();
    typingDebounce?.cancel();

    // Liberar memoria de los FocusNode
    _emailFocusNode.dispose();
    _passwordFocusNode.dispose();

    super.dispose();
  }
}
import Foundation

/// JavaFX stubs for HMCL compatibility
class JavaFXLibrary {
    weak var jvm: SimpleJVM?
    
    init(jvm: SimpleJVM) {
        self.jvm = jvm
    }
    
    func registerAll(classLoader: BootstrapClassLoader) {
        // javafx.application
        registerApplication(classLoader)
        registerPlatform(classLoader)
        
        // javafx.stage  
        registerStage(classLoader)
        registerWindow(classLoader)
        
        // javafx.scene
        registerScene(classLoader)
        registerNode(classLoader)
        registerParent(classLoader)
        registerRegion(classLoader)
        registerPane(classLoader)
        registerStackPane(classLoader)
        registerBorderPane(classLoader)
        registerVBox(classLoader)
        registerHBox(classLoader)
        
        // javafx.scene.control
        registerControl(classLoader)
        registerButton(classLoader)
        registerLabel(classLoader)
        registerTextField(classLoader)
        registerTextArea(classLoader)
        registerListView(classLoader)
        registerScrollPane(classLoader)
        registerProgressBar(classLoader)
        
        // javafx.scene.image
        registerImage(classLoader)
        registerImageView(classLoader)
        
        // javafx.scene.layout
        registerBackground(classLoader)
        
        // javafx.beans
        registerProperty(classLoader)
        
        // javafx.fxml
        registerFXMLLoader(classLoader)
        
        // JFoenix (HMCL uses this)
        registerJFoenix(classLoader)
        
        jvm?.log("[JavaFX] Registered JavaFX stubs")
    }
    
    // MARK: - javafx.application
    
    private func registerApplication(_ cl: BootstrapClassLoader) {
        let cls = JavaClass(name: "javafx/application/Application")
        cls.addMethod(JavaMethod(name: "<init>", descriptor: "()V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "launch", descriptor: "([Ljava/lang/String;)V", access: AccessFlags.PUBLIC | AccessFlags.STATIC, code: [0xb1], isStatic: true, javaClass: cls))
        cls.addMethod(JavaMethod(name: "launch", descriptor: "(Ljava/lang/Class;[Ljava/lang/String;)V", access: AccessFlags.PUBLIC | AccessFlags.STATIC, code: [0xb1], isStatic: true, javaClass: cls))
        cls.addMethod(JavaMethod(name: "start", descriptor: "(Ljavafx/stage/Stage;)V", access: AccessFlags.PUBLIC | AccessFlags.ABSTRACT, code: [0xb1], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "init", descriptor: "()V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "stop", descriptor: "()V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "getParameters", descriptor: "()Ljavafx/application/Application$Parameters;", access: AccessFlags.PUBLIC, code: [0x01, 0xb0], isStatic: false, javaClass: cls))
        cl.registerClass(cls)
    }
    
    private func registerPlatform(_ cl: BootstrapClassLoader) {
        let cls = JavaClass(name: "javafx/application/Platform")
        cls.addMethod(JavaMethod(name: "runLater", descriptor: "(Ljava/lang/Runnable;)V", access: AccessFlags.PUBLIC | AccessFlags.STATIC, code: [0xb1], isStatic: true, javaClass: cls))
        cls.addMethod(JavaMethod(name: "isFxApplicationThread", descriptor: "()Z", access: AccessFlags.PUBLIC | AccessFlags.STATIC, code: [0x04, 0xac], isStatic: true, javaClass: cls))
        cls.addMethod(JavaMethod(name: "exit", descriptor: "()V", access: AccessFlags.PUBLIC | AccessFlags.STATIC, code: [0xb1], isStatic: true, javaClass: cls))
        cls.addMethod(JavaMethod(name: "setImplicitExit", descriptor: "(Z)V", access: AccessFlags.PUBLIC | AccessFlags.STATIC, code: [0xb1], isStatic: true, javaClass: cls))
        cl.registerClass(cls)
    }
    
    // MARK: - javafx.stage
    
    private func registerStage(_ cl: BootstrapClassLoader) {
        let cls = JavaClass(name: "javafx/stage/Stage")
        cls.addMethod(JavaMethod(name: "<init>", descriptor: "()V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "show", descriptor: "()V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "hide", descriptor: "()V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "close", descriptor: "()V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "setTitle", descriptor: "(Ljava/lang/String;)V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "setScene", descriptor: "(Ljavafx/scene/Scene;)V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "getScene", descriptor: "()Ljavafx/scene/Scene;", access: AccessFlags.PUBLIC, code: [0x01, 0xb0], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "setWidth", descriptor: "(D)V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "setHeight", descriptor: "(D)V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "setResizable", descriptor: "(Z)V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "initStyle", descriptor: "(Ljavafx/stage/StageStyle;)V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "setOnCloseRequest", descriptor: "(Ljavafx/event/EventHandler;)V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cl.registerClass(cls)
        
        // StageStyle enum
        let style = JavaClass(name: "javafx/stage/StageStyle")
        cl.registerClass(style)
    }
    
    private func registerWindow(_ cl: BootstrapClassLoader) {
        let cls = JavaClass(name: "javafx/stage/Window")
        cls.addMethod(JavaMethod(name: "getWidth", descriptor: "()D", access: AccessFlags.PUBLIC, code: [0x0e, 0xaf], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "getHeight", descriptor: "()D", access: AccessFlags.PUBLIC, code: [0x0e, 0xaf], isStatic: false, javaClass: cls))
        cl.registerClass(cls)
    }
    
    // MARK: - javafx.scene
    
    private func registerScene(_ cl: BootstrapClassLoader) {
        let cls = JavaClass(name: "javafx/scene/Scene")
        cls.addMethod(JavaMethod(name: "<init>", descriptor: "(Ljavafx/scene/Parent;)V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "<init>", descriptor: "(Ljavafx/scene/Parent;DD)V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "getRoot", descriptor: "()Ljavafx/scene/Parent;", access: AccessFlags.PUBLIC, code: [0x01, 0xb0], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "setRoot", descriptor: "(Ljavafx/scene/Parent;)V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "getStylesheets", descriptor: "()Ljavafx/collections/ObservableList;", access: AccessFlags.PUBLIC, code: [0x01, 0xb0], isStatic: false, javaClass: cls))
        cl.registerClass(cls)
    }
    
    private func registerNode(_ cl: BootstrapClassLoader) {
        let cls = JavaClass(name: "javafx/scene/Node")
        cls.addMethod(JavaMethod(name: "setVisible", descriptor: "(Z)V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "isVisible", descriptor: "()Z", access: AccessFlags.PUBLIC, code: [0x04, 0xac], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "setStyle", descriptor: "(Ljava/lang/String;)V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "getStyleClass", descriptor: "()Ljavafx/collections/ObservableList;", access: AccessFlags.PUBLIC, code: [0x01, 0xb0], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "setOnMouseClicked", descriptor: "(Ljavafx/event/EventHandler;)V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cl.registerClass(cls)
    }
    
    private func registerParent(_ cl: BootstrapClassLoader) {
        let cls = JavaClass(name: "javafx/scene/Parent")
        cls.addMethod(JavaMethod(name: "getChildrenUnmodifiable", descriptor: "()Ljavafx/collections/ObservableList;", access: AccessFlags.PUBLIC, code: [0x01, 0xb0], isStatic: false, javaClass: cls))
        cl.registerClass(cls)
    }
    
    private func registerRegion(_ cl: BootstrapClassLoader) {
        let cls = JavaClass(name: "javafx/scene/layout/Region")
        cls.addMethod(JavaMethod(name: "<init>", descriptor: "()V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "setPrefSize", descriptor: "(DD)V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "setBackground", descriptor: "(Ljavafx/scene/layout/Background;)V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cl.registerClass(cls)
    }
    
    private func registerPane(_ cl: BootstrapClassLoader) {
        let cls = JavaClass(name: "javafx/scene/layout/Pane")
        cls.addMethod(JavaMethod(name: "<init>", descriptor: "()V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "getChildren", descriptor: "()Ljavafx/collections/ObservableList;", access: AccessFlags.PUBLIC, code: [0x01, 0xb0], isStatic: false, javaClass: cls))
        cl.registerClass(cls)
    }
    
    private func registerStackPane(_ cl: BootstrapClassLoader) {
        let cls = JavaClass(name: "javafx/scene/layout/StackPane")
        cls.addMethod(JavaMethod(name: "<init>", descriptor: "()V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "<init>", descriptor: "([Ljavafx/scene/Node;)V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "getChildren", descriptor: "()Ljavafx/collections/ObservableList;", access: AccessFlags.PUBLIC, code: [0x01, 0xb0], isStatic: false, javaClass: cls))
        cl.registerClass(cls)
    }
    
    private func registerBorderPane(_ cl: BootstrapClassLoader) {
        let cls = JavaClass(name: "javafx/scene/layout/BorderPane")
        cls.addMethod(JavaMethod(name: "<init>", descriptor: "()V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "setTop", descriptor: "(Ljavafx/scene/Node;)V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "setBottom", descriptor: "(Ljavafx/scene/Node;)V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "setLeft", descriptor: "(Ljavafx/scene/Node;)V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "setRight", descriptor: "(Ljavafx/scene/Node;)V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "setCenter", descriptor: "(Ljavafx/scene/Node;)V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cl.registerClass(cls)
    }
    
    private func registerVBox(_ cl: BootstrapClassLoader) {
        let cls = JavaClass(name: "javafx/scene/layout/VBox")
        cls.addMethod(JavaMethod(name: "<init>", descriptor: "()V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "<init>", descriptor: "(D)V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "getChildren", descriptor: "()Ljavafx/collections/ObservableList;", access: AccessFlags.PUBLIC, code: [0x01, 0xb0], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "setSpacing", descriptor: "(D)V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cl.registerClass(cls)
    }
    
    private func registerHBox(_ cl: BootstrapClassLoader) {
        let cls = JavaClass(name: "javafx/scene/layout/HBox")
        cls.addMethod(JavaMethod(name: "<init>", descriptor: "()V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "<init>", descriptor: "(D)V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "getChildren", descriptor: "()Ljavafx/collections/ObservableList;", access: AccessFlags.PUBLIC, code: [0x01, 0xb0], isStatic: false, javaClass: cls))
        cl.registerClass(cls)
    }
    
    // MARK: - javafx.scene.control
    
    private func registerControl(_ cl: BootstrapClassLoader) {
        let cls = JavaClass(name: "javafx/scene/control/Control")
        cl.registerClass(cls)
    }
    
    private func registerButton(_ cl: BootstrapClassLoader) {
        let cls = JavaClass(name: "javafx/scene/control/Button")
        cls.addMethod(JavaMethod(name: "<init>", descriptor: "()V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "<init>", descriptor: "(Ljava/lang/String;)V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "setText", descriptor: "(Ljava/lang/String;)V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "setOnAction", descriptor: "(Ljavafx/event/EventHandler;)V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cl.registerClass(cls)
    }
    
    private func registerLabel(_ cl: BootstrapClassLoader) {
        let cls = JavaClass(name: "javafx/scene/control/Label")
        cls.addMethod(JavaMethod(name: "<init>", descriptor: "()V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "<init>", descriptor: "(Ljava/lang/String;)V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "setText", descriptor: "(Ljava/lang/String;)V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "getText", descriptor: "()Ljava/lang/String;", access: AccessFlags.PUBLIC, code: [0x01, 0xb0], isStatic: false, javaClass: cls))
        cl.registerClass(cls)
    }
    
    private func registerTextField(_ cl: BootstrapClassLoader) {
        let cls = JavaClass(name: "javafx/scene/control/TextField")
        cls.addMethod(JavaMethod(name: "<init>", descriptor: "()V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "getText", descriptor: "()Ljava/lang/String;", access: AccessFlags.PUBLIC, code: [0x01, 0xb0], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "setText", descriptor: "(Ljava/lang/String;)V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cl.registerClass(cls)
    }
    
    private func registerTextArea(_ cl: BootstrapClassLoader) {
        let cls = JavaClass(name: "javafx/scene/control/TextArea")
        cls.addMethod(JavaMethod(name: "<init>", descriptor: "()V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "getText", descriptor: "()Ljava/lang/String;", access: AccessFlags.PUBLIC, code: [0x01, 0xb0], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "setText", descriptor: "(Ljava/lang/String;)V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cl.registerClass(cls)
    }
    
    private func registerListView(_ cl: BootstrapClassLoader) {
        let cls = JavaClass(name: "javafx/scene/control/ListView")
        cls.addMethod(JavaMethod(name: "<init>", descriptor: "()V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "getItems", descriptor: "()Ljavafx/collections/ObservableList;", access: AccessFlags.PUBLIC, code: [0x01, 0xb0], isStatic: false, javaClass: cls))
        cl.registerClass(cls)
    }
    
    private func registerScrollPane(_ cl: BootstrapClassLoader) {
        let cls = JavaClass(name: "javafx/scene/control/ScrollPane")
        cls.addMethod(JavaMethod(name: "<init>", descriptor: "()V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "setContent", descriptor: "(Ljavafx/scene/Node;)V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cl.registerClass(cls)
    }
    
    private func registerProgressBar(_ cl: BootstrapClassLoader) {
        let cls = JavaClass(name: "javafx/scene/control/ProgressBar")
        cls.addMethod(JavaMethod(name: "<init>", descriptor: "()V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "<init>", descriptor: "(D)V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "setProgress", descriptor: "(D)V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cl.registerClass(cls)
    }
    
    // MARK: - javafx.scene.image
    
    private func registerImage(_ cl: BootstrapClassLoader) {
        let cls = JavaClass(name: "javafx/scene/image/Image")
        cls.addMethod(JavaMethod(name: "<init>", descriptor: "(Ljava/lang/String;)V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "<init>", descriptor: "(Ljava/io/InputStream;)V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cl.registerClass(cls)
    }
    
    private func registerImageView(_ cl: BootstrapClassLoader) {
        let cls = JavaClass(name: "javafx/scene/image/ImageView")
        cls.addMethod(JavaMethod(name: "<init>", descriptor: "()V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "<init>", descriptor: "(Ljavafx/scene/image/Image;)V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "setImage", descriptor: "(Ljavafx/scene/image/Image;)V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cl.registerClass(cls)
    }
    
    // MARK: - javafx.scene.layout
    
    private func registerBackground(_ cl: BootstrapClassLoader) {
        let cls = JavaClass(name: "javafx/scene/layout/Background")
        cls.addMethod(JavaMethod(name: "<init>", descriptor: "([Ljavafx/scene/layout/BackgroundFill;)V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cl.registerClass(cls)
        
        let fill = JavaClass(name: "javafx/scene/layout/BackgroundFill")
        cl.registerClass(fill)
    }
    
    // MARK: - javafx.beans
    
    private func registerProperty(_ cl: BootstrapClassLoader) {
        let list = JavaClass(name: "javafx/collections/ObservableList")
        list.addMethod(JavaMethod(name: "add", descriptor: "(Ljava/lang/Object;)Z", access: AccessFlags.PUBLIC, code: [0x04, 0xac], isStatic: false, javaClass: list))
        list.addMethod(JavaMethod(name: "addAll", descriptor: "([Ljava/lang/Object;)Z", access: AccessFlags.PUBLIC, code: [0x04, 0xac], isStatic: false, javaClass: list))
        cl.registerClass(list)
        
        let handler = JavaClass(name: "javafx/event/EventHandler")
        cl.registerClass(handler)
    }
    
    // MARK: - javafx.fxml
    
    private func registerFXMLLoader(_ cl: BootstrapClassLoader) {
        let cls = JavaClass(name: "javafx/fxml/FXMLLoader")
        cls.addMethod(JavaMethod(name: "<init>", descriptor: "()V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "<init>", descriptor: "(Ljava/net/URL;)V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "load", descriptor: "()Ljava/lang/Object;", access: AccessFlags.PUBLIC, code: [0x01, 0xb0], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "setRoot", descriptor: "(Ljava/lang/Object;)V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cls.addMethod(JavaMethod(name: "setController", descriptor: "(Ljava/lang/Object;)V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
        cl.registerClass(cls)
    }
    
    // MARK: - JFoenix (Material Design for JavaFX)
    
    private func registerJFoenix(_ cl: BootstrapClassLoader) {
        // HMCL uses JFoenix for Material Design components
        let classes = [
            "com/jfoenix/controls/JFXButton",
            "com/jfoenix/controls/JFXTextField",
            "com/jfoenix/controls/JFXPasswordField",
            "com/jfoenix/controls/JFXProgressBar",
            "com/jfoenix/controls/JFXListView",
            "com/jfoenix/controls/JFXDialog",
            "com/jfoenix/controls/JFXDialogLayout",
            "com/jfoenix/controls/JFXSpinner",
            "com/jfoenix/controls/JFXTabPane",
            "com/jfoenix/controls/JFXComboBox",
            "com/jfoenix/controls/JFXCheckBox",
            "com/jfoenix/controls/JFXToggleButton",
            "com/jfoenix/effects/JFXDepthManager",
            "com/jfoenix/svg/SVGGlyph"
        ]
        
        for className in classes {
            let cls = JavaClass(name: className)
            cls.addMethod(JavaMethod(name: "<init>", descriptor: "()V", access: AccessFlags.PUBLIC, code: [0xb1], isStatic: false, javaClass: cls))
            cl.registerClass(cls)
        }
    }
}
